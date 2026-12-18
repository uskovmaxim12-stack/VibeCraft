(()=>{
  const toggle=document.querySelector('[data-menu]');
  const nav=document.querySelector('[data-links]');
  if(toggle&&nav){
    const close=()=>{
      nav.classList.remove('open');
      toggle.setAttribute('aria-expanded','false');
      toggle.setAttribute('aria-label','Открыть меню');
      toggle.textContent='☰';
    };
    toggle.addEventListener('click',()=>{
      const open=nav.classList.toggle('open');
      toggle.setAttribute('aria-expanded',String(open));
      toggle.setAttribute('aria-label',open?'Закрыть меню':'Открыть меню');
      toggle.textContent=open?'×':'☰';
    });
    nav.querySelectorAll('a').forEach(a=>a.addEventListener('click',close));
    document.addEventListener('keydown',e=>{if(e.key==='Escape')close()});
    document.addEventListener('click',e=>{
      if(!nav.contains(e.target)&&!toggle.contains(e.target))close();
    });
  }
  document.querySelectorAll('[data-year]').forEach(x=>x.textContent=new Date().getFullYear());
})();