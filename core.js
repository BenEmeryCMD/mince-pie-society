export const categories = [
  ['design', 'Topping design', 'A little star? A snowy sugar dusting?'],
  ['pastry', 'Pastry taste', 'Buttery, rich, and worth the crumbs?'],
  ['bake', 'Pastry quality & bake', 'Golden and crisp. No soggy bottoms.'],
  ['filling', 'Mincemeat taste', 'Fruit, spice, and all things nice.'],
  ['ratio', 'Filling-to-pastry ratio', 'The perfect balance in every bite.'],
  ['festive', 'Festive factor', 'Does it taste like Christmas?'],
  ['value', 'Value for money', 'Would you happily buy another box?']
];
export const blank = () => ({tasters:[],brands:[],reviews:[]});
export function validScores(scores) { return scores && Object.keys(scores).length === categories.length && categories.every(([k])=>Number.isInteger(scores[k]) && scores[k]>=1 && scores[k]<=5); }
export function average(review, category='overall') {return category==='overall' ? categories.reduce((s,[k])=>s+review.scores[k],0)/categories.length : review.scores[category];}
export function rankings(data,category='overall',taster='all') {
 const rows=data.brands.map(b=>{const reviews=data.reviews.filter(r=>r.brand===b.id&&(taster==='all'||r.taster===taster));return {...b,count:reviews.length,score:reviews.length?reviews.reduce((s,r)=>s+average(r,category),0)/reviews.length:0};}).filter(b=>b.count).sort((a,b)=>b.score-a.score||a.name.localeCompare(b.name));
 let rank=0; return rows.map((b,i)=>{if(i===0||Math.abs(b.score-rows[i-1].score)>1e-9)rank=i+1;return {...b,rank};});
}
export function mutate(data,action,payload) {
 const next=structuredClone(data);
 if(action==='add_taster'||action==='add_brand'){
  const list=action==='add_taster'?next.tasters:next.brands;
  const name=payload.name.trim();if(!name||name.length>80)throw Error('Please use a name between 1 and 80 characters.');
  if(!list.some(x=>x.name.toLocaleLowerCase()===name.toLocaleLowerCase()))list.push({id:crypto.randomUUID(),name});
 } else if(action==='save_review'){
  if(!next.tasters.some(x=>x.id===payload.taster)||!next.brands.some(x=>x.id===payload.brand)||!validScores(payload.scores))throw Error('Choose a taster, a brand, and all seven star ratings.');
  if(typeof payload.notes!=='string'||payload.notes.length>1200)throw Error('Please keep tasting notes under 1,200 characters.');
  next.reviews=next.reviews.filter(r=>!(r.taster===payload.taster&&r.brand===payload.brand));
  next.reviews.push({...payload,updated:new Date().toISOString()});
 } else if(action!=='get') throw Error('Unknown action');
 return next;
}
