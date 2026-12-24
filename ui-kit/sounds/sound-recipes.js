// FINAL SOUNDS: open, got, right, wrongG, pause, play2, busonB, busoff2, dzB1, dzB2, done.
// The other entries are older tries that were not chosen. The app ships the WAV files next to this file.
// Every Blyndfold sound is worked out from these few numbers. No audio files.
// A note is [start s, pitch Hz, length s, loudness 0-1].
const SR=44100,D5=587.33,Fs5=739.99,A5=880,B5=987.77,D6=1174.66,A4=440,D4=293.66;
const SCALE=[D6,1318.51,1479.98,1760,1975.53];           // right answers climb this as a streak grows
// grid(step, rows): each row is [pitch, pattern, loudness, length]. X is a strong hit, x a lighter one.
const grid=(e,rows)=>rows.flatMap(([f,p,g,len])=>[...p].flatMap((c,i)=>c==='.'?[]:[[i*e,f,len||.22,g*(c==='X'?1:.68)]]));
const FELT={parts:[[1,1,1],[2,.16,.6],[3.93,.20,.14]],attack:.004,ring:.75,echo:.05,gain:1.22};
const STYLES={
 mix:{name:'Your mix',about:'Felt, with the sounds you liked and new versions of the ones you did not.',...FELT},
 glass:{name:'Glass',about:'Clear and bright, like tapping a thin glass.',parts:[[1,1,1],[2.76,.28,.42],[5.40,.10,.18]],attack:.002,ring:1.25,echo:.16,gain:1},
 felt:{name:'Felt',about:'Warm and soft, like a small wooden mallet.',parts:[[1,1,1],[2,.16,.6],[3.93,.20,.14]],attack:.004,ring:.75,echo:.05,gain:1.22},
 drop:{name:'Drop',about:'Round and playful, like a water drop.',parts:[[1,1,1],[2,.08,.5]],attack:.005,ring:.6,echo:.10,slide:.55,gain:1.4}
};
const SOUNDS={
 open:{t:'Answer now',d:'The app is listening. You will hear this one the most.',n:[[0,D5,.13,.42],[.075,A5,.22,.5]]},
 got:{t:'Got it',d:'Your movement was read.',n:[[0,A5,.09,.44]]},
 // In Felt, Right is now right-1.wav to right-5.wav, made by make-right-sounds.py (Vince, 2026-12-24).
 right:{t:'Right',d:'A quick tone with a tiny confetti pop. Tap again and it climbs, as it would in a streak.',n:s=>[[0,SCALE[s]*.75,.10,.40],[.055,SCALE[s],.30,.55]],pop:1},
 wrongA:{t:'Wrong 1: falling',d:'Two soft low notes going down. The gentlest one.',n:[[0,A4,.16,.52],[.12,329.63,.34,.56]]},
 wrongE:{t:'Wrong 2: small step',d:'Two notes close together, going down. Quicker and lighter than falling.',n:[[0,A4,.11,.50],[.085,369.99,.26,.52]]},
 wrongF:{t:'Wrong 3: three steps',d:'Three quick notes walking down.',n:[[0,D5,.10,.42],[.085,A4,.11,.48],[.17,329.63,.36,.56]]},
 wrongG:{t:'Wrong 4: soft chord',d:'Two low notes played together, once. Calm and short.',n:[[0,329.63,.30,.42],[.012,261.63,.34,.46]]},
 pause:{t:'Pause',d:'Two notes going down.',n:[[0,A5,.16,.42],[.11,D5,.32,.46]]},
 play2:{mix:1,t:'Play again',d:'Two quick taps and a bright chord, like a count-in. Nothing like Pause now.',n:[[0,A4,.10,.42],[.12,A4,.10,.42],[.25,D5,.40,.32],[.25,Fs5,.40,.27],[.25,A5,.40,.26]]},
 play:{old:1,t:'Play again',d:'Two low notes going up.',n:[[0,A4,.16,.46],[.11,D5,.32,.46]]},
 busonA:{old:1,t:'Bus mode on 1: setting off',d:'A low note, a quick climb and a bright chord. A bus pulling away.',n:[[0,D4,.45,.50],[.13,A4,.22,.38],[.23,D5,.22,.40],[.33,Fs5,.22,.40],[.46,A5,.7,.40],[.46,D6,.7,.34],[.62,1760,.5,.20]]},
 busoffA:{old:1,t:'Bus mode off 1: arriving',d:'The same tune turned around, settling on the low note.',n:[[0,A5,.25,.38],[0,D6,.25,.32],[.15,Fs5,.22,.40],[.25,D5,.22,.40],[.35,A4,.25,.40],[.50,D4,.8,.55],[.50,D5,.7,.22]]},
 busonB:{t:'Bus mode on: stop bell',d:'A quick ding-ding like the stop bell, then a lift.',n:[[0,D6,.2,.48],[.14,D6,.35,.44],[.40,A5,.25,.38],[.52,B5,.25,.38],[.64,D6,.8,.44],[.64,Fs5,.8,.32]]},
 busoff2:{mix:1,t:'Bus mode off',d:'The same ding-ding, then it steps down and settles on the home note, as an answer to Bus mode on.',n:[[0,D6,.2,.48],[.14,D6,.35,.44],[.42,Fs5,.26,.42],[.58,659.26,.28,.42],[.80,D5,.85,.42],[.80,D4,.85,.33]]},
 busoffB:{old:1,t:'Bus mode off 2: stop bell',d:'The same ding-ding, then a soft landing.',n:[[0,D6,.2,.48],[.14,D6,.35,.44],[.40,B5,.25,.38],[.52,A5,.25,.38],[.64,D5,.8,.46],[.64,Fs5,.8,.30]]},
 doze1:{old:1,t:'Dozing, first call',d:'A short tune with a beat, after 8 seconds with your head down.',n:[[0,D4,.3,.6],[.5,A4/2,.3,.6],[1,D4,.3,.6],[1.5,A4/2,.3,.6],[0,D5,.25,.75],[.25,D5,.2,.65],[.375,Fs5,.25,.75],[.625,A5,.35,.85],[1,D5,.25,.75],[1.25,D5,.2,.65],[1.375,A5,.25,.8],[1.625,D6,.8,.95]]},
 doze2:{old:1,t:'Dozing, second call',d:'The same beat, faster, higher and louder. In the app it loops until you lift your head.',n:[0,1.6].flatMap(o=>[[o,D4,.24,.7],[o+.4,A4,.2,.55],[o+.8,D4,.24,.7],[o+1.2,A4,.2,.55],[o,D6,.22,.95],[o+.2,A5,.18,.8],[o+.3,B5,.2,.85],[o+.5,D6,.25,.95],[o+.8,D6,.22,.95],[o+1,B5,.18,.85],[o+1.1,D6,.2,.95],[o+1.3,o?1760:1479.98,o?.6:.25,1]])},
 dzA1:{mix:1,t:'Dozing 1, first call: bounce',d:'A bouncy off-beat groove.',n:grid(.155,[[D4,'X..X..X.X..X..X.',.62,.26],[Fs5,'..x.x..x..x.x..x',.42,.14],[A5,'..x.x..x..x.x..x',.42,.14],[D6,'X.........X.....',.72,.3],[B5,'...X..X......X..',.66,.26]])},
 dzA2:{mix:1,t:'Dozing 1, second call: bounce',d:'The same groove, faster, fuller and louder.',n:grid(.128,[[D4,'X..X..X.X..X..X.X..X..X.X..X..X.',.72,.24],[D5,'X..X..X.X..X..X.X..X..X.X..X..X.',.42,.2],[Fs5,'..x.x..x..x.x..x..x.x..x..x.x..x',.5,.14],[A5,'..x.x..x..x.x..x..x.x..x..x.x..x',.5,.14],[D6,'X.....X...X...X.X.....X.........',.9,.26],[B5,'...X.........X.....X.....X......',.85,.24],[1479.98,'..........................X...X.',.9,.34]])},
 dzB1:{mix:1,t:'Dozing 2, first call: knock-knock tune',d:'The old "shave and a haircut" rhythm, left hanging so your brain wants the ending.',n:[[0,D6,.3,.8],[0,D4,.3,.5],[.32,A5,.2,.7],[.48,A5,.2,.7],[.64,B5,.3,.8],[.64,D4,.3,.5],[.96,A5,.4,.78]]},
 dzB2:{mix:1,t:'Dozing 2, second call: knock-knock tune',d:'The full tune with its two-note ending, louder, played twice.',n:[0,2.1].flatMap(o=>[[0,D6,.3,1],[0,D5,.3,.6],[.26,A5,.2,.85],[.39,A5,.2,.85],[.52,B5,.3,1],[.52,D5,.3,.6],[.78,A5,.35,.95],[1.30,1108.73,.25,1],[1.30,A4,.25,.7],[1.56,D6,.45,1],[1.56,D5,.45,.7]].map(n=>[n[0]+o,...n.slice(1)]))},
 dzC1:{mix:1,t:'Dozing 3, first call: rolling',d:'A quick, even pattern that rolls along like train wheels.',n:grid(.135,[[D5,'X.x.x.x.X.x.x.x.',.58,.18],[A5,'.x...x...x...x.x',.62,.18],[B5,'...X.......X....',.70,.2],[D6,'.......X.....X..',.74,.24],[D4,'X.......X.......',.60,.3]])},
 dzC2:{mix:1,t:'Dozing 3, second call: rolling',d:'The same pattern, faster and climbing.',n:grid(.112,[[D5,'X.x.x.x.X.x.x.x.X.x.x.x.X.x.x.x.',.66,.18],[A5,'.x...x...x...x.x.x...x...x...x.x',.78,.18],[B5,'...X.......X.......X.......X....',.88,.2],[D6,'.......X.....X.........X.....X..',.95,.22],[1479.98,'...................X.......X...X',.8,.22],[D4,'X...X...X...X...X...X...X...X...',.68,.24]])},
 done:{t:'Set finished',d:'A small finish for the end of a set.',n:[[0,D5,.3,.40],[.10,Fs5,.3,.42],[.20,A5,.35,.45],[.32,D6,1.1,.55]]}
};
function render(style,key,streak=0){
 const S=STYLES[style],s=SOUNDS[key],notes=typeof s.n==='function'?s.n(streak):s.n;
 const end=Math.max(.45,...notes.map(n=>n[0]+n[2]*S.ring*1.6)),N=Math.ceil((end+.35)*SR),y=new Float32Array(N);
 for(const [t0,f,len,g] of notes){const i0=Math.round(t0*SR),L=len*S.ring;
  for(const [mult,amp,decay] of S.parts){let ph=0;const T=L*decay,n=Math.min(N-i0,Math.ceil(T*1.6*SR));if(f*mult>16000)continue;
   for(let i=0;i<n;i++){const t=i/SR,k=S.slide?1-S.slide*Math.exp(-t/.018):1;ph+=2*Math.PI*f*mult*k/SR;
    const env=Math.min(1,t/S.attack)*Math.exp(-t*4.2/T)*Math.min(1,(n-i)/600);y[i0+i]+=Math.sin(ph)*env*g*amp*.5*S.gain}}}
 if(s.pop){let r=7+streak;const rnd=()=>(r=(r*16807)%2147483647)/2147483647*2-1; // six tiny ticks, like confetti
  for(let k=0;k<6;k++){const i0=Math.round((.05+k*.021+Math.abs(rnd())*.012)*SR),f=2600+Math.abs(rnd())*3200;for(let i=0;i<420;i++)y[i0+i]+=Math.sin(2*Math.PI*f*i/SR)*Math.exp(-i/70)*.10*(1-k*.12)}}
 const d1=Math.round(.083*SR),d2=Math.round(.137*SR);for(let i=N-1;i>=0;i--){let v=y[i];if(i>d1)v+=y[i-d1]*S.echo;if(i>d2)v+=y[i-d2]*S.echo*.6;y[i]=Math.tanh(v*1.15)*.9}
 return y;
}
