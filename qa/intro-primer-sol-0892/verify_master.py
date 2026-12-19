"""Objective native Master gate; does not report listening or prove mix aesthetics."""
import argparse, hashlib, json, subprocess as sp, wave
from pathlib import Path
import numpy as np
from scipy.signal import correlate

STEM="res://assets/music/cinema/intro_primer_sol.ogg"
NIGHT="res://assets/music/noche.ogg"
NIGHT_SHA="006bd6c61a68969450ee55c0ef3b3768ca903f1bc1498747b89750319d7d3e26"
SCRIPT_SHA="2b1974365b7a7dc0b41812bf88daa803c2d54834237d80a54e28423c74c93964"
TAIL="res://assets/music/darsena.ogg"
PORT_SHA="c51ee205a1ffdbee656706053da7e2c66c0ca4f45a856477bc2fbc2169755efe"
TRACK_SHA="34cbd69502f71b227556078a0938f2161e6c6f45fbb8262377d2cf6e373bf20a"
V3_SHA="dc67a8f25cdf8e0ab4969218e943d276264cab918b9041b5976b2dc86206022b"
POINTS={"entry":[59.5,59.9,60.,60.1,60.3,60.7,61.5],
        "exit":[77.8,78.3,82.,84.65,85.,88.8,89.,89.2,90.25]}
GAIN=10**(-3./20.)
WINDOWS=((78.65,79.70),(81.55,83.5),(85.62,87.48),(89.24,90.02))

def expanded(path,r):
    cmd=['ffmpeg','-nostdin','-v','error','-i',str(path),'-ar',str(r),'-ac','2','-f','f32le','-']
    return np.frombuffer(sp.check_output(cmd),'<f4').reshape(-1,2)

def db(x):
    return float(20*np.log10(max(1.e-12,np.sqrt(np.mean(np.asarray(x)**2)))))

def wave_ref(stem,tail,r):
    return np.vstack((stem[round(16.5*r):29*r],tail[26*r:round(27.25*r)]*GAIN))

def entry_ref(night,stem,r):
    return np.vstack((night[round(16.8*r):18*r]*10**(-8./20.),stem[:round(1.5*r)]))

def match(actual,expected,a,b,r,start=76.5):
    p,q=round((a-start)*r),round((b-start)*r)
    margin=round(.12*r)
    short=expected[p:q]
    observed=actual[p-margin:q+margin]
    assert len(observed)==len(short)+2*margin
    # Compare mono to find lag; compare stereo after alignment for amplitude and identity.
    mono=observed.mean(1)
    target=short.mean(1)
    c=correlate(mono,target,mode='valid')
    ss=np.r_[0,np.cumsum(mono**2)]
    n=len(target)
    norm=np.sqrt(np.clip(ss[n:]-ss[:-n],0,None)*np.dot(target,target))
    scores=np.divide(c,norm,out=np.zeros_like(c),where=norm>1.e-10)
    i=int(scores.argmax())
    segment=observed[i:i+n]
    assert np.std(segment)>1.e-10 and np.std(short)>1.e-10, 'empty signal'
    quality=np.corrcoef(segment.ravel(),short.ravel())[0,1]
    shift=(i-margin)/r
    delta=db(segment)-db(short)
    assert quality>=.93 and abs(shift)<.105 and abs(delta)<=.65,(a,b,quality,shift,delta)
    return dict(story=[a,b],shift_ms=round(1000*shift,3),corr=round(float(quality),6),gain_delta_dB=round(delta,3))

def validate(samples,reference,r):
    assert samples.ndim==2 and samples.shape[1]==2 and abs(len(samples)/r-13.75)<=.2
    quiet=db(samples[int(.25*r):int(1.20*r)])
    assert quiet<=-70.,quiet
    findings=[match(samples,reference,a,b,r) for a,b in WINDOWS]
    shifts=[x['shift_ms'] for x in findings]
    assert max(shifts)-min(shifts)<=85,shifts
    return {'unscored_76.75_77.70_rms_dBFS':round(quiet,3),'windows':findings}

# Join alignment is fixed from unaffected musical material on each side.
# Never re-align a suspicious 20ms slice: that would accept a repeated attack.
ANCHORS={60.:((59.05,59.72),(60.30,61.25)),89.:((87.35,88.55),(89.24,90.02))}

def validate_join(samples,reference,r,start,join):
    assert samples.ndim==2 and samples.shape[1]==2 and abs(len(samples)-len(reference))/r<=.2
    alignments=[match(samples,reference,a,b,r,start) for a,b in ANCHORS[join]]
    lags=[round(x["shift_ms"]*r/1000.) for x in alignments]
    assert abs(lags[1]-lags[0])<=round(.032*r), ("join clock",join,lags)
    center=round((join-start)*r)
    width=round(.020*r)
    guard=round(.014*r)
    extent=round(.194*r)
    worst=[]
    for direction,lag in zip((-1,1),lags):
        for d in range(guard,extent,width):
            left=center+d if direction==1 else center-d-width
            target=reference[left:left+width]
            observed=samples[left+lag:left+lag+width]
            assert target.shape==observed.shape==(width,2)
            level=db(target)
            delta=db(observed)-level
            residual=db(observed-target)
            if level>=-58.:
                quality=np.corrcoef(observed.ravel(),target.ravel())[0,1] if np.std(observed)>1.e-10 else 0.
                assert abs(delta)<=2.8 and quality>=.86 and residual-level<=-5., ("local music mismatch",join,direction,d/r,delta,quality,residual-level)
            else:
                # The composed near-silence at entry is a valid part of the music.
                assert residual<=max(-64.,level-4.), ("unexpected audio in near silence",join,direction,d/r,residual)
            worst.append(residual)
    physical=samples[center+min(lags)-guard:center+max(lags)+guard]
    envelope=reference[center-extent:center+extent]
    peak=float(np.max(np.abs(physical)))
    slope=float(np.max(np.abs(np.diff(physical,axis=0))))
    # Allow the legitimate un-normalized stock step and a one-block placement ambiguity,
    # not an unbounded hole in the detection window or a spurious impulse.
    max_peak=max(.025,1.35*float(np.max(np.abs(envelope))))
    max_slope=max(.014,1.65*float(np.max(np.abs(np.diff(envelope,axis=0)))))
    assert peak<=max_peak and slope<=max_slope, ("isolated impulse",join,peak,slope,max_peak,max_slope)
    return dict(boundary_story_s=join, anchors=alignments, windows_checked=len(worst),
                allowed_near_boundary_timing_ms=round(1000*guard/r,3),
                max_local_residual_dBFS=round(max(worst),3),
                center_peak_FS=round(peak,6),center_largest_sample_step_FS=round(slope,6))

def assert_trace(x,r,count,kind):
    start,end,join={"entry":(58.8,61.5,60.),"exit":(76.5,90.25,89.)}[kind]
    assert x["schema"]==2 and x["kind"]==kind and x["story_start"]==start and x["story_end"]==end
    assert x["master_db"]==0.0 and x["cinema_fx_instances"]==0 and x["sfx_muted"] is True and x["music_muted"] is False and x["stereo"] is True
    assert x["driver"]=="Dummy" and x["cinema_sha"]==V3_SHA and x["cinema_audio_sha"]==SCRIPT_SHA and x["score_asset_sha"]==TRACK_SHA
    assert x["sample_rate"]==r and x["pcm_bytes"]==count*4 and .0<x["max_step"]<=.10
    assert end-start-.005<=x["wall_seconds"]<=end-start+.45
    assert [row[0] for row in x["points"]]==POINTS[kind]
    for at,wall,path,position,gain in x["points"]:
        if kind=="entry" and at<join:
            source,phase,level=NIGHT,at-42.,-8.
        elif kind=="exit" and at>=join:
            source,phase,level=TAIL,at-63.,-3.
        else:
            source,phase,level=STEM,at-60.,0.
        assert path==source and abs(gain-level)<.05
        assert abs(wall-(at-start))<=.17
        if at==join:
            assert position is None, "skip pre-audio-block position"
        else:
            assert type(position) in (float,int) and abs(position-phase)<=.22

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("stock_music_directory",type=Path)
    parser.add_argument("capture_dir",type=Path)
    parser.add_argument("--asset",type=Path,required=True)
    a=parser.parse_args()
    stock=a.stock_music_directory/'noche.ogg'
    tail=a.stock_music_directory/'darsena.ogg'
    for f,d in ((a.asset,TRACK_SHA),(stock,NIGHT_SHA),(tail,PORT_SHA)):
        assert hashlib.sha256(f.read_bytes()).hexdigest()==d, str(f)
    findings={}
    for kind,start,end,join in (("entry",58.8,61.5,60.),("exit",76.5,90.25,89.)):
        file_base=a.capture_dir/f"primer-sol-{kind}-master"
        with wave.open(str(file_base.with_suffix('.wav')),'rb') as f:
            assert f.getnchannels()==2 and f.getsampwidth()==2 and f.getcomptype()=='NONE'
            r,count=f.getframerate(),f.getnframes()
            assert r in (44100,48000) and abs(count/r-(end-start))<=.20
            raw=f.readframes(count)
            samples=np.frombuffer(raw,'<i2').reshape(-1,2)/32768.
        assert samples.max()<.98 and samples.min()>-.98
        trace=json.loads(file_base.with_suffix(".json").read_text())
        assert trace["pcm_sha256"]==hashlib.sha256(raw).hexdigest()
        assert_trace(trace,r,count,kind)
        stem=expanded(a.asset,r)
        expected=entry_ref(expanded(stock,r),stem,r) if kind=="entry" else wave_ref(stem,expanded(tail,r),r)
        findings[kind]={"seam":validate_join(samples,expected,r,start,join)}
        if kind=="exit":
            findings[kind]["arc"]=validate(samples,expected,r)
    print(json.dumps(findings,indent=2))
    print("PRIMER_SOL_NATIVE_PCM:PASS — source identity and both seams; not listening")

if __name__=="__main__":
    main()
