// Reverb-tail policy and render-side meter. No locks, allocations or scheduling.
// Only the logically paused output runs this; normal playback is untouched.
#pragma once
#include <math.h>
#include <stdbool.h>
#include <stdint.h>

// RT60 describes a relative -60 dB decay, not silence. Allow another half
// RT60 for a -90 dB decay, reflection time, the DSP FIFO and final fade.
#define SGReverbTailMaximumSeconds 12.0
#define SGReverbTailFadeSeconds 0.35
#define SGReverbTailDrainSeconds 0.10
#define SGReverbTailQuietSeconds 0.40
#define SGReverbTailQuietPeak 0.0000316227766f // -90 dBFS peak, both channels

static inline double SGReverbTailBudget(double rt60, double reflectionDelay) {
    return fmin(SGReverbTailMaximumSeconds, 1.5 * rt60 + reflectionDelay + 0.45);
}

typedef struct {
    double quietSeconds;
    float gain;
} SGReverbTailMeter;

static inline void SGReverbTailResetMeter(SGReverbTailMeter *meter) {
    meter->quietSeconds = 0;
    meter->gain = 1;
}

// A monotonic half-cosine to zero before the safety deadline. Leave a
// final silent hardware slice so a wall-clock stop cannot cut the fade
// between callbacks. Early completion measures the *unfaded* signal.
static inline float SGReverbTailTargetGain(double elapsed, double limit) {
    double remaining = limit - fmin(SGReverbTailDrainSeconds, limit*0.25) - elapsed;
    if (remaining <= 0) return 0;
    if (remaining >= SGReverbTailFadeSeconds) return 1;
    return (float)(0.5 - 0.5*cos(3.14159265358979323846 * remaining / SGReverbTailFadeSeconds));
}

// Measure the real post-DSP stereo peak while applying the final fade only
// when necessary. The previous buffer's gain is the next buffer's starting
// gain even if callback timing jitters. No ultrasonic/phase cancellation.
static inline float SGReverbTailProcess(SGReverbTailMeter *meter, float *left, float *right,
                                        uint32_t count, double rate, double elapsed, double limit) {
    if (!count || !(rate > 0) || !isfinite(rate)) return INFINITY;
    float from = meter->gain;
    float to = fminf(from, SGReverbTailTargetGain(elapsed + count/rate, limit));
    float peak = 0;
    for (uint32_t i = 0; i < count; i++) {
        float l = left[i], r = right[i];
        if (!isfinite(l) || !isfinite(r)) peak = INFINITY;
        else peak = fmaxf(peak, fmaxf(fabsf(l), fabsf(r)));
        if (from != 1 || to != 1) {
            float gain = from + (to-from)*((float)(i+1)/count);
            left[i] = gain > 0 ? l*gain : 0;
            right[i] = gain > 0 ? r*gain : 0;
        }
    }
    meter->gain = to;
    return peak;
}

static inline bool SGReverbTailObserve(SGReverbTailMeter *meter, float peak,
                                      uint32_t frames, double rate, double elapsed) {
    if (!(rate > 0) || !isfinite(rate) || !isfinite(peak) || peak > SGReverbTailQuietPeak) {
        meter->quietSeconds = 0;
        return false;
    }
    meter->quietSeconds += frames/rate;
    // The full quiet window exceeds even Cathedral's 150 ms reflection delay
    // and the engine's primed block, so a transient gap is not a stop signal.
    return elapsed >= SGReverbTailQuietSeconds && meter->quietSeconds >= SGReverbTailQuietSeconds;
}
