const fs=require('node:fs'),vm=require('node:vm'),assert=require('node:assert/strict');
const html=fs.readFileSync(process.argv[2]||__dirname+'/../Album_zycia.html','utf-8'),code=html.match(/<script>([\s\S]*)<\/script>/)[1];
const base=__dirname+'/../';
const db=JSON.stringify(JSON.parse(fs.readFileSync(base+'pola.json','utf-8')));
assert(html.includes(fs.readFileSync(base+'Trasa.svg').toString('base64')));
const logic=code.slice(code.indexOf('const TYPES='),code.indexOf('const $='));
const simulate=`
assert.equal(sets({serce:1,puchar:2,gory:4}),1)
assert.equal(score({serce:1,puchar:2,gory:4}),9)
assert.equal(points({serce:1,puchar:2,gory:4},'serce'),3)
let cover=new Set(),paths=0,buy=0;
for(let mask=0;mask<192;mask++)for(const hop of [1,3,6]){
 const g=createGame(),p=actor(g);
 let left=mask,stage=0,steps=0;
 while(g.phase!=='done'){
  cover.add(p.at); assert(++steps<700);assert(p.moneta>=0&&p.moneta<3);
  switch(g.phase){
  case 'ready':assert(roll(g,hop));break;
  case 'move':assert(step(g,fields));break;
  case 'trade':{const k=missing(p)[0],delta=points(p,k),prev=score(p);assert(choose(g,fields,TYPES.indexOf(k)));assert.equal(score(p),prev+delta);buy++;break;}
  case 'fork':{stage++;const n=fields[p.at].opcje.length;assert(choose(g,fields,left%n));left=Math.floor(left/n);break}
  default:throw Error(g.phase)
  }
 }
 cover.add(p.at);assert.equal(p.at,fields.length-1);assert.equal(stage,7);assert.equal(left,0);paths++;
}
assert.equal(cover.size,fields.length);
for(let count=1;count<=4;count++){
 const g=createGame(count);
 let loops=0;
 while(g.phase!=='done'){
  const p=actor(g);assert(!p.done);assert(++loops<3000);
  switch(g.phase){case 'ready':roll(g,(loops%6)+1);break;
   case 'move':step(g,fields);break;
   case 'fork':choose(g,fields,0);break;
   case 'trade':choose(g,fields,loops%3);break;}
 }
 assert(g.players.every(p=>p.done));
 assert(!roll(g,2));assert(!choose(g,fields,1));assert(!step(g,fields));
}
for(const steps of [1,4]) {
 const g=createGame(),p=actor(g);
 p.at=15;p.moneta=2;assert(roll(g,steps));step(g,fields);
 assert.equal(g.phase,'fork');assert(choose(g,fields,1));assert.equal(g.phase,'trade');assert.equal(p.moneta,1);assert.equal(g.left,steps-1);
 assert(choose(g,fields,2));assert.equal(p.gory,1);assert.equal(p.route,1);
 if(steps===1)assert(roll(g,1));
 step(g,fields);
 assert.equal(p.at,fields[16].dalej[1].pole);
}
console.log('PASS',paths,'routes,',cover.size,'fields,',buy,'coin trades, 1-4 players, travel after exact and partial fork landings');
`;
vm.runInNewContext(logic+simulate,{fields:JSON.parse(db),console,assert});
const elements={};
function el(){
 return {innerHTML:'',textContent:'',hidden:false,style:{},clientWidth:360,clientHeight:265,firstChild:{},events:{},showModal(){this.open=true},close(){this.open=false},setPointerCapture(){},getBoundingClientRect(){return {left:0,top:0}},addEventListener(key,fn){this.events[key]=fn},querySelectorAll(){return []}};
}
const document={getElementById(id){return elements[id]??=el()}};
const window={addEventListener(){},scrollTo(){}};
const check=`
(async()=>{
assert.equal(db,JSON.stringify(fields));
for(const [width,height] of [[320,244],[372,341],[724,400],[1120,810]]){
 viewport.clientWidth=width;viewport.clientHeight=height;resize();
 $('full').onclick();
 for(const f of fields){
  const pos=position({at:f.nr-1});
  const ev={clientX:pos[0],clientY:pos[1],pointerId:1,button:0,pointerType:'touch'};
  viewport.events.pointerdown(ev);viewport.events.pointerup(ev);
  assert($('body').innerHTML.includes(esc(f.nazwa)));
  modal.close();
 }
}
for(let n=1;n<5;n++){
 reset(n);
 let turns=0;
 while(game.phase!=='done'){
  assert(++turns<1000);
  if(game.phase==='ready')await run();
  else if(game.phase==='fork'||game.phase==='trade')await run(0);
  else throw Error('Not ready or waiting for player');
  assert(!busy);assert(!$('score').innerHTML.includes('undefined'));
 }
 assert($('action').innerHTML.includes('Zagraj ponownie'));
 for(const player of game.players){
  assert.equal(journey(player).length,7);
  assert($('action').innerHTML.includes(journey(player).join(' › ')));
  assert($('action').innerHTML.includes(souvenir(player)));
 }
 assert.equal(souvenir({serce:1,puchar:1,gory:1}),'Człowiek renesansu');
 assert.equal(souvenir({serce:1,puchar:1,gory:2}),'Łowca przygód');
 assert.equal(souvenir({serce:1,puchar:3,gory:2}),'Mistrz wyzwań');
 assert.equal(souvenir({serce:5,puchar:3,gory:2}),'Dusza towarzystwa');
}
console.log('PASS all field taps across 4 sizes, animation controller for 1,2,3,4 players');
})()`;
vm.runInNewContext(code+check,{console,document,window,db,assert,matchMedia(){return {matches:true}},setTimeout(fn){fn()}}).catch(e=>{console.error(e);process.exitCode=1});
