const vm=require("node:vm"), fs=require('node:fs'), assert=require('node:assert/strict')
class Element {
 constructor(){this.children=[];this.selectedIndex=0;this.value=''}
 add(o){this.children.push(o)}
 append(...nodes){this.children.push(...nodes)}
 replaceChildren(){this.children=[]}
 pause(){}
 play(){return Promise.resolve()}
 click(){this.clicked=true}
}
const els={}
const get=id=>els[id]??=new Element()
let exported
const context={document:{createElement:()=>new Element(),getElementById:get},Option:Element,URL:{createObjectURL:b=>{exported=b;return 'offline'}},setTimeout:()=>{},confirm:()=>true,Blob}
const script=fs.readFileSync(__dirname+'/playtest.html','utf8').split('<script>')[1].split('</script>')[0]
vm.runInNewContext(script,context)
function choose(i){els.person.selectedIndex=i;els.person.onchange()}
function answer(group,i,value){const s=els[group].children[i].children[0];s.value=value;s.onchange()}
async function test(){
 assert.equal(els.film.src,"1A.mp4"); assert.equal(els.reveal.hidden,true)
 els.reveal.onclick();assert.equal(els.report.textContent,'')
 for(let k=0;k<6;k++){
  choose(k)
  assert.equal(els.film.src,k%2?'1B.mp4':'1A.mp4')
  els.notes.value='test '+k;els.notes.oninput()
  for(let i=0;i<4;i++)answer('tasks',i,i===3?'否':'是')
  for(let i=0;i<6;i++)answer('rating',i,k===0?'否':'是')
 }
 assert.equal(els.reveal.hidden,false)
 els.reveal.onclick();assert(els.report.textContent.includes('三幕全对 5/6'));assert(els.report.textContent.includes('达到本轮'))
 const clock=els.milestones.children[7].children[1]
 clock.value='301';clock.valueAsNumber=301;clock.oninput();assert(els.reveal.hidden)
 clock.value='245.2';clock.valueAsNumber=245.2;clock.oninput();assert(!els.reveal.hidden)
 els.save.onclick()
 const data=JSON.parse(await exported.text())
 assert.equal(data.rows[5].times['封卡'],245.2)
 data.study='older-version'
 await els.load.onchange({target:{files:[new Blob([JSON.stringify(data)])]}});assert(els.warning.textContent.includes('失败'))
 choose(1);assert.equal(els.notes.value,'test 1')
 answer('rating',0,'否');els.reveal.onclick();assert(els.report.textContent.includes("三幕全对 4/6"));assert(els.report.textContent.includes('需复查'))
 answer('tasks',3,'是');assert(els.reveal.hidden);assert(els.warning.textContent.includes('互斥'))
 await els.load.onchange({target:{files:[new Blob(['{}'])]}});assert(els.warning.textContent.includes('失败'));assert(els.reveal.hidden)
 await els.load.onchange({target:{files:[exported]}});assert.equal(els.notes.value,'test 1');assert(!els.reveal.hidden)
 els.reveal.onclick();assert(els.report.textContent.includes('达到本轮'))
 console.log('Synthetic form checks passed')
}
test()
