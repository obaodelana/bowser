const icons = {
  spaces:'<rect x="4" y="7" width="13" height="13" rx="2"/><path d="M8 4h10a2 2 0 0 1 2 2v10"/>',
  settings:'<path d="m9 3-.6 2.4-2 .9L4.2 6 2.7 8.6l1.6 1.8v2.3l-1.6 1.8L4.2 17l2.2-.3 2 .9L9 20h3l.6-2.4 2-.9 2.2.3 1.5-2.5-1.6-1.8v-2.3l1.6-1.8L16.8 6l-2.2.3-2-.9L12 3z" transform="translate(1.5 .5)"/><circle cx="12" cy="12" r="3"/>',
  search:'<circle cx="10.5" cy="10.5" r="6.5"/><path d="m16 16 4 4"/>',
  plus:'<path d="M12 5v14M5 12h14"/>',
  back:'<path d="m14 6-6 6 6 6M8 12h12"/>',forward:'<path d="m10 6 6 6-6 6M4 12h12"/>',
  panel:'<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M9 5v14"/>',
  split:'<rect x="3" y="5" width="18" height="14" rx="2"/><path d="M15 5v14"/>',
  book:'<path d="M12 5c-3-2-6-2-9-1v15c3-1 6-1 9 1 3-2 6-2 9-1V4c-3-1-6-1-9 1v15"/>',
  more:'<circle cx="5" cy="12" r=".8"/><circle cx="12" cy="12" r=".8"/><circle cx="19" cy="12" r=".8"/>',
  pin:'<path d="m9 3 9 3-3 4 1 5-5-1-4 3-1-5 4-3zM7 17l-4 4"/>',
  chevrons:'<path d="m9 8 3-3 3 3m-6 8 3 3 3-3"/>',
  moon:'<path d="M20.5 14A8.5 8.5 0 0 1 10 3.5 8.5 8.5 0 1 0 20.5 14Z"/>',
  sun:'<circle cx="12" cy="12" r="4"/><path d="M12 2v2m0 16v2M2 12h2m16 0h2M5 5l1.5 1.5m11 11L19 19M5 19l1.5-1.5m11-11L19 5"/>',
  close:'<path d="m6 6 12 12M6 18 18 6"/>'
};
function drawIcons(root=document){root.querySelectorAll('[data-icon]').forEach(el=>{el.innerHTML=`<svg viewBox="0 0 24 24" aria-hidden="true">${icons[el.dataset.icon]||''}</svg>`;});}
const browser=document.querySelector('.browser');
const article=document.querySelector('#reading-column');
const descriptions={
  familiar:['01','Familiar, with a little more room.','Classic browser chrome. A soft canvas. The text comes first.'],
  glass:['02','A reading room made of light.','One glass canvas. Uninterrupted text. Soft, measured depth.'],
  reading:['03','Less browser. More book.','A quieter rail, flatter surfaces, and a more generous reading rhythm.']
};
const passages={
  john:{title:'John 1',kicker:'The Gospel according to John',heading:'The Word made flesh',verses:[
    'In the beginning was the Word, and the Word was with God, and the Word was God.',
    'The same was in the beginning with God.',
    'All things were made by him; and without him was not any thing made that was made.',
    'In him was life; and the life was the light of men.',
    'And the light shineth in darkness; and the darkness comprehended it not.',
    'There was a man sent from God, whose name was John.',
    'The same came for a witness, to bear witness of the Light, that all men through him might believe.',
    'He was not that Light, but was sent to bear witness of that Light.',
    'That was the true Light, which lighteth every man that cometh into the world.',
    'He was in the world, and the world was made by him, and the world knew him not.',
    'He came unto his own, and his own received him not.',
    'But as many as received him, to them gave he power to become the sons of God, even to them that believe on his name:',
    'Which were born, not of blood, nor of the will of the flesh, nor of the will of man, but of God.',
    'And the Word was made flesh, and dwelt among us, (and we beheld his glory, the glory as of the only begotten of the Father,) full of grace and truth.'
  ]},
  psalm:{title:'Psalm 23',kicker:'The Book of Psalms',heading:'A Psalm of David',verses:[
    'The LORD is my shepherd; I shall not want.',
    'He maketh me to lie down in green pastures: he leadeth me beside the still waters.',
    'He restoreth my soul: he leadeth me in the paths of righteousness for his name’s sake.',
    'Yea, though I walk through the valley of the shadow of death, I will fear no evil: for thou art with me; thy rod and thy staff they comfort me.',
    'Thou preparest a table before me in the presence of mine enemies: thou anointest my head with oil; my cup runneth over.',
    'Surely goodness and mercy shall follow me all the days of my life: and I will dwell in the house of the LORD for ever.'
  ]},
  romans:{title:'Romans 8',kicker:'The Epistle to the Romans',heading:'Life in the Spirit',verses:[
    'There is therefore now no condemnation to them which are in Christ Jesus, who walk not after the flesh, but after the Spirit.',
    'For the law of the Spirit of life in Christ Jesus hath made me free from the law of sin and death.',
    'For what the law could not do, in that it was weak through the flesh, God sending his own Son in the likeness of sinful flesh, and for sin, condemned sin in the flesh:',
    'That the righteousness of the law might be fulfilled in us, who walk not after the flesh, but after the Spirit.',
    'For they that are after the flesh do mind the things of the flesh; but they that are after the Spirit the things of the Spirit.',
    'For to be carnally minded is death; but to be spiritually minded is life and peace.',
    'Because the carnal mind is enmity against God: for it is not subject to the law of God, neither indeed can be.',
    'So then they that are in the flesh cannot please God.'
  ]},
  genesis:{title:'Genesis 1',kicker:'The First Book of Moses',heading:'The beginning',verses:[
    'In the beginning God created the heaven and the earth.',
    'And the earth was without form, and void; and darkness was upon the face of the deep. And the Spirit of God moved upon the face of the waters.',
    'And God said, Let there be light: and there was light.',
    'And God saw the light, that it was good: and God divided the light from the darkness.',
    'And God called the light Day, and the darkness he called Night. And the evening and the morning were the first day.',
    'And God said, Let there be a firmament in the midst of the waters, and let it divide the waters from the waters.',
    'And God made the firmament, and divided the waters which were under the firmament from the waters which were above the firmament: and it was so.',
    'And God called the firmament Heaven. And the evening and the morning were the second day.'
  ]}
};
let currentTab='john';
function topLine(){return `<div class="reading-topline"><div class="reading-tools" aria-hidden="true"><span class="type-tool">Aa</span><span data-icon="more"></span></div></div>`;}
function chapter(title,kicker){return `<header class="chapter-heading"><div><p class="chapter-kicker">${kicker}</p><h1>${title}</h1></div><div class="chapter-navigation" aria-hidden="true"><span data-icon="back"></span><span data-icon="forward"></span></div></header>`;}
function setPage(page,tab){
  browser.dataset.page=page;
  document.querySelector('.context-menu').hidden=true;
  document.querySelector('#menu-example').setAttribute('aria-pressed','false');
  article.hidden=page==='new';
  document.querySelector('.new-tab-page').hidden=page!=='new';
  document.querySelectorAll('.state-controls [data-page]').forEach(b=>b.setAttribute('aria-pressed',String(b.dataset.page===page)));
  if(page==='commentary') currentTab='commentary';
  else if(page==='bible') currentTab=tab||(currentTab==='commentary'?'john':currentTab);
  document.querySelectorAll('.tab').forEach(b=>{
    const active=page!=='new'&&b.dataset.tab===currentTab;
    b.classList.toggle('active',active);
    if(active)b.setAttribute('aria-current','page');else b.removeAttribute('aria-current');
  });
  const address=document.querySelector('#address-text');
  document.querySelector('.translation-control').hidden=page!=='bible';
  if(page==='new'){address.textContent='New tab';}
  else if(page==='commentary'){
    address.innerHTML='John 1 <span class="address-divider">/</span> <span class="address-secondary">Matthew Henry’s Commentary</span>';
    article.innerHTML=topLine('MATTHEW HENRY’S COMMENTARY')+chapter('John 1:1–5','The Gospel according to John')+`<div class="scripture"><h2>The eternal Word</h2><p>In the beginning was the Word. The opening words of John’s Gospel direct our attention beyond the beginning of creation, to the One who already was.</p><p>Here the Word is distinguished from the Father, and yet declared to be God. Before the world was made, there was fellowship; before there was time, there was the Word.</p><h2>All things were made by him</h2><p>The creation is not independent of its Creator. Every thing that has come into being owes its existence to him. The same Word who is revealed in the Gospel is the source of all life.</p><h2>The light of men</h2><p>Life and light belong together in this passage. The light shines in darkness: it is not extinguished by the darkness into which it comes. John begins with this assurance before he tells the story of the Word dwelling among us.</p></div><p class="source-note">Illustrative commentary text for layout review, not a quotation from Matthew Henry. Final commentary content is not selected.</p>`;
  }else{
    const p=passages[currentTab];
    address.textContent=p.title;
    article.innerHTML=topLine('KING JAMES VERSION')+chapter(p.title,p.kicker)+`<div class="scripture"><h2>${p.heading}</h2>${p.verses.map((v,i)=>`<p><sup class="verse">${i+1}</sup>${v}</p>`).join('')}</div><p class="source-note">King James Version · Scripture text in the public domain in the United States.<br>Section headings are illustrative editorial labels.</p>`;
  }
  document.querySelector('#content-scroll').scrollTop=0;
  drawIcons(article);
}
document.querySelectorAll('[data-direction]').forEach(b=>{
  if(b.tagName!=='BUTTON')return;
  b.addEventListener('click',()=>{
    browser.dataset.direction=b.dataset.direction;
    document.querySelectorAll('.directions button').forEach(x=>x.setAttribute('aria-pressed',String(x===b)));
    const [n,title,description]=descriptions[b.dataset.direction];
    document.querySelector('.direction-number').textContent=n;
    document.querySelector('#direction-title').textContent=title;
    document.querySelector('#direction-description').textContent=description;
  });
});
document.querySelectorAll('button[data-page]').forEach(b=>b.addEventListener('click',()=>setPage(b.dataset.page,b.dataset.tab)));
document.querySelector('.theme-toggle').addEventListener('click',()=>{
  const dark=document.body.classList.toggle('dark');
  const button=document.querySelector('.theme-toggle');
  button.setAttribute('aria-label',`Switch to ${dark?'light':'dark'} theme`);
  button.querySelector('.theme-label').textContent=dark?'Light':'Dark';
  button.querySelector('[data-icon]').dataset.icon=dark?'sun':'moon';drawIcons(button);
});
function toggleMenu(){
  const menu=document.querySelector('.context-menu');
  menu.hidden=!menu.hidden;
  document.querySelector('#menu-example').setAttribute('aria-pressed',String(!menu.hidden));
}
document.querySelector('#menu-example').addEventListener('click',toggleMenu);
document.querySelectorAll('.tab').forEach(tab=>tab.addEventListener('contextmenu',event=>{event.preventDefault();document.querySelector('.context-menu').hidden=false;document.querySelector('#menu-example').setAttribute('aria-pressed','true');}));
document.addEventListener('keydown',event=>{if(event.key==='Escape'){document.querySelector('.context-menu').hidden=true;document.querySelector('#menu-example').setAttribute('aria-pressed','false');}});
// Lightweight, in-memory space fixtures for visual review, not saved product data.
const spaces=[
  {name:'Gospel of John',pinned:['john','psalm','commentary'],open:['romans','genesis']},
  {name:'Psalms & prayer',pinned:['psalm'],open:[]},
  {name:'Beginnings',pinned:['genesis'],open:['john']}
];
let activeSpace=0;
const spaceMenu=document.querySelector('#study-spaces');
function renderSpaces(){
  const list=document.querySelector('#space-options');
  list.replaceChildren();
  spaces.forEach((space,index)=>{
    const button=document.createElement('button');
    button.type='button';button.className='space-option';button.setAttribute('aria-pressed',String(index===activeSpace));
    const name=document.createElement('span');name.textContent=space.name;
    const count=document.createElement('small');count.textContent=`${space.pinned.length} pinned · ${space.open.length} open`;
    button.append(name,count);button.addEventListener('click',()=>selectSpace(index));list.append(button);
  });
}
function selectSpace(index){
  activeSpace=index;
  const space=spaces[index];
  document.querySelector('#current-space').textContent=space.name;
  const pinnedNav=document.querySelector('nav[aria-label="Pinned tabs"]');
  const openNav=document.querySelector('nav[aria-label="Open tabs"]');
  const tabs=new Map([...document.querySelectorAll('.tab')].map(tab=>[tab.dataset.tab,tab]));
  tabs.forEach(tab=>{tab.hidden=!space.pinned.includes(tab.dataset.tab)&&!space.open.includes(tab.dataset.tab);});
  space.pinned.forEach(id=>pinnedNav.append(tabs.get(id)));
  space.open.forEach(id=>openNav.append(tabs.get(id)));
  const first=space.pinned[0]||space.open[0];
  setPage(first==='commentary'?'commentary':first?'bible':'new',first);
  renderSpaces();spaceMenu.hidePopover();
}
document.querySelector('#new-space-button').addEventListener('click',()=>{
  document.querySelector('#new-space-form').hidden=false;
  document.querySelector('#space-name').focus();
});
document.querySelector('#new-space-form').addEventListener('submit',event=>{
  event.preventDefault();const input=document.querySelector('#space-name');const name=input.value.trim();if(!name)return;
  spaces.push({name,pinned:[],open:[]});selectSpace(spaces.length-1);input.value='';event.currentTarget.hidden=true;
});
drawIcons();setPage('bible','john');renderSpaces();
