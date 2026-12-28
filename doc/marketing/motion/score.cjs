// Original 120 bpm score. Render stereo float PCM with frame-aligned cues.
const fs=require('node:fs');
const rate=48000, tau=2*Math.PI, mix=new Float32Array(21*rate*2);
let seed=741;
function noise(){seed=(Math.imul(seed,1664525)+1013904223)>>>0;return seed/2147483648-1}
function sound(start,seconds,pan,synth){
  const first=Math.round(start*rate), n=Math.min(Math.floor(rate*seconds),mix.length/2-first);
  const l=Math.sqrt((1-pan)/2),r=Math.sqrt((1+pan)/2);
  for(let i=0;i<n;i++){
    const t=i/rate, j=(first+i)*2;
    const v=synth(t)*Math.min(1,i/100,(n-i)/800);
    mix[j]+=v*l;mix[j+1]+=v*r;
  }
}
const freq=note=>tau*440*2**((note-69)/12);
const chords=[[38,57,64,66,73],[35,54,62,69,73],[31,55,62,66,69],[33,52,59,64,71],[35,54,62,66,73],[31,55,59,62,69],[38,54,57,64,69]];
for(const [bar,chord] of chords.entries()){
  const at=bar*3;
  chord.forEach((note,i)=>{
    const w=freq(note);
    sound(at,3.65,i?(i%2?-.4:.4):0,t=>{
      const a=Math.min(1,t/.28,(3.65-t)/.95);
      return (i?.037:.105)*a*(Math.sin(w*t)+.46*Math.sin(w*t*1.003)+.21*Math.sin(2*w*t));
    });
  });
  const pattern=bar%2?[1,3,2,4,3,2]:[2,1,4,3,2,4];
  for(let i=0;i<6;i++){
    if(bar===6 && i>1)break;
    const w=freq(chord[pattern[i]]+(i%3===2?12:0));
    sound(at+i*.5+(i===3?.25:0),1.5,(i%2?-.48:.48),t=>
      .115*Math.exp(-4*t)*(Math.sin(w*t)+.35*Math.sin(2.002*w*t)*Math.exp(-9*t)));
    if(i%2===0 && bar<6)sound(at+i*.5,.45,0,t=>.42*Math.exp(-12*t)*Math.sin(tau*(49*t+1.8*(1-Math.exp(-39*t)))));
    if(bar>0&&bar<6)sound(at+i*.5+.25,.08,.2,t=>noise()*.055*Math.exp(-58*t));
  }
}
for(const [i,at] of [1.48,2.04,3.1,4.64,6.26,6.95,7.4,7.85,11.1,14.45,17.3,18.42].entries()){
  const w=freq([86,81,78,85,74,81,86,90,76,81,78,86][i]);
  sound(at,.7,0,t=>.19*Math.exp(-9*t)*Math.sin(t*w)+.19*noise()*Math.exp(-110*t));
}
for(const at of [2.8,5.45,8.64,10.4,13.25,16.5]){
  let low=0;
  sound(at,.88,.17,t=>{
    low+=.085*(noise()-low);
    return low*.33*Math.sin(Math.PI*t/.88)**2
  });
}
for(let i=0;i<mix.length;i++)mix[i]=Math.tanh(1.62*mix[i])*Math.min(1,(mix.length-i)/(rate*1.9));
fs.mkdirSync('build',{recursive:true});
fs.writeFileSync('build/score.f32',Buffer.from(mix.buffer));
