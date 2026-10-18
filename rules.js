(function(){
  const $ = (id)=>document.getElementById(id);
  const esc=(s)=>String(s??'').replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;').replaceAll('"','&quot;').replaceAll("'","&#039;");

  async function load(){
    $('msg').textContent='';
    const r = await api('rules/list');
    if(!r.ok){ $('msg').textContent='Hata: '+(r.data.error||'unknown'); return; }
    const rules = r.data.rules || [];
    if(!rules.length){ $('list').innerHTML = '<div class="text-slate-400">Henüz kural eklenmemiş.</div>'; return; }

    $('list').innerHTML = `<ol class="list-decimal pl-5 space-y-2 text-sm text-slate-100">
      ${rules.map(x=>`<li class="rounded-2xl px-3 py-3 bg-black/20 border border-white/10"><span>${esc(x.text)}</span></li>`).join('')}
    </ol>`;
  }

  document.addEventListener('DOMContentLoaded', load);
})(); 
