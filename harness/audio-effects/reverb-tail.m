// Real Apple Reverb2, using synthetic test tones only. A long room must not
// stop at RT60 while output is still above the quiet floor.
#import <Foundation/Foundation.h>
#import <assert.h>
#import "SGDSPEffects.h"
#import "SGReverbTail.h"

static double dB(float v) { return 20*log10(fmax(1e-12,v)); }

static void checkTail(int preset, int amount, double rate) {
    SGDSPReverb *room = SGDSPReverbCreate(rate,preset,amount);
    assert(room);
    float l[kSGDSPEffectMaxFrames],r[kSGDSPEffectMaxFrames];
    unsigned excite = (unsigned)(5*rate/kSGDSPEffectMaxFrames);
    for (unsigned j=0;j<excite;j++) {
        for (unsigned i=0;i<kSGDSPEffectMaxFrames;i++)
            l[i]=r[i]=.6f*sinf(2*M_PI*73*(j*kSGDSPEffectMaxFrames+i)/rate);
        SGDSPReverbRun(room,l,r,kSGDSPEffectMaxFrames);
    }
    const double limit = SGDSPReverbTailSeconds(preset);
    assert(limit > 0 && limit <= SGReverbTailMaximumSeconds);
    SGReverbTailMeter meter;
    SGReverbTailResetMeter(&meter);
    double at=0, stopped=0;
    float oldPeak=0, finalPeak=0;
    bool quiet=false;
    while (at<limit) {
        uint32_t count=kSGDSPEffectMaxFrames;
        if (at+count/rate>limit) count=(uint32_t)ceil((limit-at)*rate);
        memset(l,0,sizeof l);memset(r,0,sizeof r);
        SGDSPReverbRun(room,l,r,count);
        float peak=SGReverbTailProcess(&meter,l,r,count,rate,at,limit);
        at += count/rate;
        if (fabs(at-6.8)<.06) oldPeak=fmaxf(oldPeak,peak);
        if (!stopped && SGReverbTailObserve(&meter,peak,count,rate,at)) {
            stopped=at;quiet=true;finalPeak=peak;
        }
        // Keep rendering after the first stop observation in the offline test
        // to expose any later peaks; a quiet gap is not a silent tail.
        if (stopped) assert(peak <= SGReverbTailQuietPeak);
    }
    assert(at>=limit && meter.gain<1e-5);
    assert(quiet);
    assert(stopped >= SGReverbTailQuietSeconds && finalPeak <= SGReverbTailQuietPeak);
    if (preset==8 && amount==100 && rate==48000) {
        printf("Cathedral at legacy 6.8s: %.1f dBFS; quiet at %.2fs (cap %.2fs)\n",dB(oldPeak),stopped,limit);
        assert(oldPeak>SGReverbTailQuietPeak); // red on RT60 cutoff
        assert(stopped>6.8);
    }
    printf("PASS preset=%d mix=%d rate=%.0f quiet=%.2fs limit=%.2fs peak=%.1fdBFS\n",
           preset,amount,rate,stopped,limit,dB(finalPeak));
    SGDSPReverbFree(room);
}

static void checkMeter(void) {
    SGReverbTailMeter m;
    SGReverbTailResetMeter(&m);
    assert(!SGReverbTailObserve(&m,0,18000,48000,.375));
    assert(!SGReverbTailObserve(&m,SGReverbTailQuietPeak*2,1024,48000,.40)); // a reflection resets the quiet window
    assert(!SGReverbTailObserve(&m,0,18000,48000,.8));
    assert(SGReverbTailObserve(&m,0,2000,48000,.85));
    assert(!SGReverbTailObserve(&m,INFINITY,1024,48000,.9));
    SGReverbTailResetMeter(&m);
    // Opposite phase is still loud in both channels, even when mono is zero.
    float l[480], r[480];
    for (int i=0;i<480;i++){l[i]=.5f;r[i]=-.5f;}
    assert(SGReverbTailProcess(&m,l,r,480,48000,1,5)==.5f);
    assert(l[0]==.5f&&r[0]==-.5f&&m.gain==1);
    // Persistent sound (e.g. ambient effect) cannot hold hardware forever.
    float previous=1;
    for (int j=0;j<35;j++) {
        for(int i=0;i<480;i++){l[i]=.5f;r[i]=-.5f;}
        float peak=SGReverbTailProcess(&m,l,r,480,48000,4.65+j*.01,5);
        assert(peak==.5f && m.gain<=previous && m.gain>=0);
        assert(fabsf(l[0]-.5f*previous)<.001f);
        assert(!SGReverbTailObserve(&m,peak,480,48000,4.66+j*.01));
        previous=m.gain;
    }
    assert(SGReverbTailTargetGain(4.901,5)==0);
    assert(m.gain==0 && l[479]==0 && r[479]==0);
    SGReverbTailResetMeter(&m);
    assert(m.gain==1 && m.quietSeconds==0);
    puts("PASS quiet hysteresis, both channels, nonfinite, continuous deadline fade, reset");
}

int main(void) {
    @autoreleasepool {
        checkMeter();
        for (int p=0;p<SGDSPReverbPresetCount;p++)
            for (int amount=50;amount<=100;amount+=50)
                for (int rate=44100;rate<=48000;rate+=3900)
                    checkTail(p,amount,rate);
        puts("PASS all reverb tail tests");
    }
}
