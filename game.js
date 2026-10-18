(function(){
  const $ = (id) => document.getElementById(id);
  const qp = (name) => new URL(location.href).searchParams.get(name);
  const escapeHtml = (s)=>String(s??"").replaceAll("&","&amp;").replaceAll("<","&lt;").replaceAll(">","&gt;").replaceAll('"',"&quot;").replaceAll("'","&#039;");

  const gameId = Number(qp("id") || 0);
  let game = null;
  let hands = [];


  const LS_KEY = (id)=>`okey101_seat_${id}`;

  function parseSeatParam(v){
    if(!v) return null;
    const parts = String(v).split(/[,\-]/).map(x=>Number(x||0)).filter(x=>x>=1 && x<=4);
    if(parts.length!==4) return null;
    const set = new Set(parts);
    if(set.size!==4) return null;
    return parts;
  }

  function getSeatOrder(){
    // Priority: URL param -> localStorage -> null
    const sp = qp("seat");
    const fromUrl = parseSeatParam(sp);
    if(fromUrl){
      try{ localStorage.setItem(LS_KEY(gameId), fromUrl.join(",")); }catch(e){}
      return fromUrl;
    }
    try{
      const v = localStorage.getItem(LS_KEY(gameId));
      const fromLs = parseSeatParam(v);
      return fromLs;
    }catch(e){ return null; }
  }

  function seatOrderLabel(order){
    const players = activePlayers();
    const nameFor = (idx)=>{
      const p = players.find(x=>x.idx===idx);
      return p ? p.name : `Oyuncu ${idx}`;
    };
    return order.map((idx,i)=>`${i+1}: ${nameFor(idx)}`).join(" • ");
  }

  function setDiffUI(diff, leaderText){
    const b = $("diffBadge");
    if(b){
      b.classList.remove("hidden");
      b.textContent = `${diff} PUAN`;
    }
    const l = $("leaderBadge");
    if(l){ l.classList.add("hidden"); l.textContent=""; }
  }


  function activePlayers(){
    const pc = Number(game?.players_count || 4);
    const names = [game?.p1, game?.p2, game?.p3, game?.p4].map(x=>String(x||"").trim());
    return names.slice(0, pc).map((n,i)=>({idx:i+1, name:n || `Oyuncu ${i+1}`}));
  }

  // ✅ Team seating order:
  // - Eğer new-game ekranından oturma düzeni (seat=) geldiyse: Koltuk 1 → 2 → 3 → 4
  // - Gelmediyse: varsayılan 1 → 2 → 3 → 4
  function dealerOrder(){
    if (!game) return [1,2,3,4];
    if (game.mode === 'team'){
      const seat = getSeatOrder();
      return seat ? seat : [1,2,3,4];
    }
    const pc = Number(game.players_count || 3);
    return pc === 3 ? [1,2,3] : [1,2,3,4];
  }

  function nextHandNo(){ return (hands?.length || 0) + 1; }

  function dealerIdxFor(handNo){
    const startPlayer = Number(game.dealer_start || 1);
    const order = dealerOrder();
    const startPos = Math.max(0, order.indexOf(startPlayer));
    const pos = (startPos + (handNo - 1)) % order.length;
    return order[pos];
  }

  function renderDealer(){
    const hn = nextHandNo();
    const di = dealerIdxFor(hn);
    const p = activePlayers().find(x=>x.idx===di);
    $("dealerName").textContent = p ? p.name : `Oyuncu ${di}`;

    if (game.mode === 'team'){
      const order = dealerOrder();
      $("dealerMeta").textContent = "";
    } else {
      $("dealerMeta").textContent = "";
    }
  }

  function teamCard(name,total,isLead,extra){
    return `<div class="glass rounded-[2.25rem] p-6 border ${isLead?'border-emerald-500/25':'border-white/10'} bg-black/10">
      <div class="text-xs tracking-wider font-semibold uppercase ${isLead?'text-emerald-200':'text-slate-300'}">${escapeHtml(name)} TAKIMI</div>
      <div class="mt-2 text-6xl font-extrabold tracking-tight">${total}</div>
      <div class="mt-2 text-sm text-slate-400">${escapeHtml(extra)}</div>
    </div>`;
  }
  function playerCard(name,total,isLead){
    return `<div class="glass rounded-[2.25rem] p-6 border ${isLead?'border-emerald-500/25':'border-white/10'} bg-black/10">
      <div class="text-xs tracking-wider font-semibold uppercase ${isLead?'text-emerald-200':'text-slate-300'}">${escapeHtml(name)}</div>
      <div class="mt-2 text-6xl font-extrabold tracking-tight">${total}</div>
    </div>`;
  }

  function renderTotals(){
    if (game.mode === "team"){
      $("teamTotals").classList.remove("hidden");
      $("soloTotals").classList.add("hidden");
      const A=Number(game.totalA||0), B=Number(game.totalB||0);
      const diff=Math.abs(A-B);
      $("teamTotals").innerHTML = [
        teamCard(game.teamA_name||"Takım A", A, A<B, `Oyuncular: ${game.p1}, ${game.p2}`),
        teamCard(game.teamB_name||"Takım B", B, B<A, `Oyuncular: ${game.p3}, ${game.p4}`)
      ].join("");
      const leader = A===B ? null : (A<B ? (game.teamA_name||"Takım A") : (game.teamB_name||"Takım B"));
      setDiffUI(diff, leader ? `Önde: ${leader}` : `Berabere`);
      $("subtitle").textContent = `Düşük puan kazanır`;
      return;
    }
    $("teamTotals").classList.add("hidden");
    $("soloTotals").classList.remove("hidden");
    const totals=[Number(game.total1||0),Number(game.total2||0),Number(game.total3||0),Number(game.total4||0)];
    const players=activePlayers();
    const activeTotals=totals.slice(0, players.length);
    const min=Math.min(...activeTotals), max=Math.max(...activeTotals);
    $("soloTotals").innerHTML = players.map((p,i)=>playerCard(p.name, activeTotals[i], activeTotals[i]===min)).join("");
    const diff = (max-min);
    const minIdx = activeTotals.indexOf(min);
    const leaderName = (minIdx>=0 && players[minIdx]) ? players[minIdx].name : null;
    setDiffUI(diff, leaderName ? `Önde: ${leaderName}` : null);
    $("subtitle").textContent = `Düşük puan kazanır`;
  }

  function renderStatus(){
    // sidebar summary values
    const hp = $("handsProgress");
    if(hp){
      const limit = Number(game.hand_limit||0) || 0;
      hp.textContent = limit ? `${hands.length}/${limit}` : `${hands.length}`;
    }
    // keep legacy status hidden but populated (debug)
    const s = $("status");
    if(!s) return;
    s.textContent = game.status === "completed"
      ? (game.mode==="team"
          ? (game.winner==="A" ? `Bitti • Kazanan: ${game.teamA_name||"Takım A"}` : game.winner==="B" ? `Bitti • Kazanan: ${game.teamB_name||"Takım B"}` : "Bitti • Berabere")
          : `Bitti • Kazanan: ${(() => {
              const wp=Number(game.winner_player||0);
              if(!wp) return "Berabere";
              const p=activePlayers().find(x=>x.idx===wp);
              return p?p.name:"-";
            })()}`
        )
      : `Devam ediyor • Son girilen el: ${hands.length}`;
  }

  async function loadRules(){
    const r = await api('rules/list');
    if (!r.ok) { $("rulesBox").innerHTML = `<div class="text-rose-200">Kurallar yüklenemedi.</div>`; return; }
    const rules = r.data.rules || [];
    if (!rules.length) { $("rulesBox").innerHTML = `<div class="text-slate-400">Kural eklenmemiş. <a class="underline" href="./admin.html#rules">Admin'den ekle</a></div>`; return; }
    $("rulesBox").innerHTML = `<ol class="list-decimal pl-5 space-y-2 text-sm text-slate-200">
      ${rules.map(x=>`<li><span class="text-slate-200">${escapeHtml(x.text)}</span></li>`).join('')}
    </ol>`;
  }

  function buildHandFormHTML(hand,isEdit=false){
    const players=activePlayers();
    const hn=isEdit?Number(hand.hand_no):nextHandNo();
    const v=hand||{};
    if (game.mode==="team"){
      const teamA_finished=Number(v.teamA_finished||0), teamB_finished=Number(v.teamB_finished||0);
      const teamAName = escapeHtml(game.teamA_name||"Takım A");
      const teamBName = escapeHtml(game.teamB_name||"Takım B");

      const playersA = players.filter(p=>p.idx===1||p.idx===2);
      const playersB = players.filter(p=>p.idx===3||p.idx===4);

      const playerCardHTML = (p)=>{
        const pts=Number(v[`p${p.idx}_points`]||0);
        const bar=Number(v[`baraj_p${p.idx}`]||0);
        return `
          <div class="rounded-[2rem] p-5 border border-white/10 bg-black/20">
            <div class="flex items-center justify-between gap-3">
              <div class="text-lg font-semibold">${escapeHtml(p.name)}</div>
              <label class="inline-flex items-center gap-2 text-xs text-slate-400">
                <span class="hidden sm:inline">BARAJ</span>
                <span class="sm:hidden">BARAJ</span>
                <span class="switch">
                  <input data-k="baraj_p${p.idx}" type="checkbox" ${bar?"checked":""} />
                  <span class="slider"></span>
                </span>
              </label>
            </div>

            <div class="mt-4 relative">
              <input data-k="p${p.idx}_points" type="number" inputmode="numeric" class="w-full px-5 py-4 rounded-2xl bg-white/5 border border-white/10 text-2xl font-semibold tracking-tight" value="${pts}" placeholder="0" />
              <div class="pointer-events-none absolute right-5 top-1/2 -translate-y-1/2 text-xs tracking-wider text-slate-400">PUAN</div>
            </div>
          </div>`;
      };

      return `
        <div class="rounded-[2rem] p-5 border border-blue-500/25 bg-blue-500/5">
          <div class="text-xs tracking-wider text-slate-400 font-semibold uppercase">Takım Bitti Bonus (-100)</div>

          <!-- Hidden checkboxes used by backend payload -->
          <input data-k="teamA_finished" type="checkbox" class="hidden" ${teamA_finished?"checked":""} />
          <input data-k="teamB_finished" type="checkbox" class="hidden" ${teamB_finished?"checked":""} />

          <div class="mt-4 grid grid-cols-1 sm:grid-cols-3 gap-3">
            <label class="pillRadio">
              <input type="radio" name="teamFinished" value="A" />
              <span>${teamAName} bitti</span>
            </label>
            <label class="pillRadio">
              <input type="radio" name="teamFinished" value="B" />
              <span>${teamBName} bitti</span>
            </label>
            <label class="pillRadio">
              <input type="radio" name="teamFinished" value="N" />
              <span>Kimse bitmedi</span>
            </label>
          </div>
        </div>

        <div class="mt-6 grid grid-cols-1 sm:grid-cols-2 gap-4">
          ${playersA.map(playerCardHTML).join("")}
          ${playersB.map(playerCardHTML).join("")}
        </div>
        <input type="hidden" data-meta="hand_no" value="${hn}" />
      `;
    }

    const blocks=players.map(p=>{
      const pts=Number(v[`p${p.idx}_points`]||0);
      const bar=Number(v[`baraj_p${p.idx}`]||0);
      const fin=Number(v[`finished_p${p.idx}`]||0);
      return `<div class="rounded-3xl p-4 border border-white/10 bg-black/20">
        <div class="font-semibold">${escapeHtml(p.name)}</div>
        <div class="mt-3 grid grid-cols-1 sm:grid-cols-3 gap-2">
          <label><div class="text-xs text-slate-400 mb-1">Puan</div>
            <input data-k="p${p.idx}_points" type="number" inputmode="numeric" class="w-full px-3 py-3 rounded-2xl bg-white/5 border border-white/10" value="${pts}"/>
          </label>
          <label class="flex items-center gap-2 rounded-2xl px-3 py-3 bg-white/5 border border-white/10">
            <input data-k="baraj_p${p.idx}" type="checkbox" class="accent-emerald-500" ${bar?"checked":""}/>
            <span class="text-sm">Baraj (-100)</span>
          </label>
          <label class="flex items-center gap-2 rounded-2xl px-3 py-3 bg-white/5 border border-white/10">
            <input data-k="finished_p${p.idx}" type="checkbox" class="accent-emerald-500" ${fin?"checked":""}/>
            <span class="text-sm">Bitti (-100)</span>
          </label>
        </div>
      </div>`;
    }).join("");

    return `<div class="text-sm text-slate-400">El No: <span class="font-semibold text-slate-200">${hn}</span></div>
      <div class="mt-3 space-y-3">${blocks}</div>
      <input type="hidden" data-meta="hand_no" value="${hn}" />`;
  }

  function readFormPayload(root,isEdit=false){
    const payload={game_id:gameId};
    payload.hand_no=Number(root.querySelector('[data-meta="hand_no"]')?.value||0);
    [1,2,3,4].forEach(i=>{payload[`p${i}_points`]=0;payload[`baraj_p${i}`]=0;payload[`finished_p${i}`]=0;});
    payload.teamA_finished=0; payload.teamB_finished=0;

    root.querySelectorAll('[data-k]').forEach(el=>{
      const k=el.getAttribute('data-k');
      payload[k]= (el.type==='checkbox') ? (el.checked?1:0) : Number(el.value||0);
    });
    if(isEdit) payload.id=Number(root.getAttribute('data-hand-id')||0);
    return payload;
  }

  
  function wireTeamFinishedRadios(root){
    if(!root) return;
    const a = root.querySelector('[data-k="teamA_finished"]');
    const b = root.querySelector('[data-k="teamB_finished"]');
    const rA = root.querySelector('input[name="teamFinished"][value="A"]');
    const rB = root.querySelector('input[name="teamFinished"][value="B"]');
    const rN = root.querySelector('input[name="teamFinished"][value="N"]');
    if(!a || !b || !rA || !rB || !rN) return;

    const syncFromHidden = ()=>{
      if(a.checked) rA.checked = true;
      else if(b.checked) rB.checked = true;
      else rN.checked = true;
    };
    const syncToHidden = ()=>{
      a.checked = !!rA.checked;
      b.checked = !!rB.checked;
    };
    [rA,rB,rN].forEach(r=> r.addEventListener('change', syncToHidden));
    syncFromHidden();
  }

function renderMainForm(){
    const hn = nextHandNo();
    const lbl = $("handNoLabel");
    if(lbl) lbl.textContent = `El No: ${hn}`;
    $("handForm").innerHTML = buildHandFormHTML(null,false);
    wireTeamFinishedRadios($("handForm"));
  }

  function playerNet(h, idx){
    const pts = Number(h[`p${idx}_points`]||0);
    const bar = Number(h[`baraj_p${idx}`]||0);
    const fin = Number(h[`finished_p${idx}`]||0);
    return pts - 100*bar - 100*fin;
  }

  function renderHandsList(){
    if(!hands.length){ $("hands").innerHTML = `<div class="text-slate-400">Henüz el girilmedi.</div>`; return; }
    const ap = activePlayers();
    const nameOf = (i)=> ap.find(x=>x.idx===i)?.name || `Oyuncu ${i}`;

    $("hands").innerHTML = hands.map(h=>{
      if (game.mode === 'team'){
        const a1 = playerNet(h,1), a2 = playerNet(h,2), b1 = playerNet(h,3), b2 = playerNet(h,4);
        return `
        <div class="rounded-3xl p-4 border border-white/10 bg-white/5">
          <div class="flex items-start justify-between gap-3">
            <div>
              <div class="font-semibold">El ${h.hand_no}</div>
              <div class="text-sm text-slate-300 mt-1">
                Takım A: <span class="font-semibold">${h.teamA_points}</span> • Takım B: <span class="font-semibold">${h.teamB_points}</span>
              </div>
            </div>
            <button data-edit="${h.id}" class="px-4 py-2 rounded-2xl bg-white/5 active:bg-white/10 border border-white/10 text-sm">Düzenle</button>
          </div>

          <div class="mt-3 grid grid-cols-1 sm:grid-cols-2 gap-2">
            <div class="rounded-3xl p-3 border border-white/10 bg-black/20">
              <div class="text-xs text-slate-400 mb-2">${escapeHtml(game.teamA_name||'Takım A')}</div>
              <div class="text-sm">${escapeHtml(nameOf(1))}: <span class="font-semibold">${a1}</span> (girilen: ${h.p1_points})</div>
              <div class="text-sm mt-1">${escapeHtml(nameOf(2))}: <span class="font-semibold">${a2}</span> (girilen: ${h.p2_points})</div>
              <div class="text-xs text-slate-500 mt-2">${h.teamA_finished==1 ? '✅ Takım bitti (-100)' : ''}</div>
            </div>
            <div class="rounded-3xl p-3 border border-white/10 bg-black/20">
              <div class="text-xs text-slate-400 mb-2">${escapeHtml(game.teamB_name||'Takım B')}</div>
              <div class="text-sm">${escapeHtml(nameOf(3))}: <span class="font-semibold">${b1}</span> (girilen: ${h.p3_points})</div>
              <div class="text-sm mt-1">${escapeHtml(nameOf(4))}: <span class="font-semibold">${b2}</span> (girilen: ${h.p4_points})</div>
              <div class="text-xs text-slate-500 mt-2">${h.teamB_finished==1 ? '✅ Takım bitti (-100)' : ''}</div>
            </div>
          </div>

          <div id="edit_${h.id}" class="hidden mt-3"></div>
        </div>`;
      }

      const pc = Number(game.players_count || 3);
      const rows = [];
      for (let i=1;i<=pc;i++){
        rows.push(`<div class="rounded-2xl px-3 py-2 bg-black/20 border border-white/10">
          <div class="text-xs text-slate-400">${escapeHtml(nameOf(i))}</div>
          <div class="text-sm mt-1">Net: <span class="font-semibold">${playerNet(h,i)}</span> • Girilen: ${h[`p${i}_points`]}</div>
        </div>`);
      }
      return `
        <div class="rounded-3xl p-4 border border-white/10 bg-white/5">
          <div class="flex items-start justify-between gap-3">
            <div>
              <div class="font-semibold">El ${h.hand_no}</div>
              <div class="text-sm text-slate-300 mt-1">Oyuncu puanları tek tek</div>
            </div>
            <button data-edit="${h.id}" class="px-4 py-2 rounded-2xl bg-white/5 active:bg-white/10 border border-white/10 text-sm">Düzenle</button>
          </div>
          <div class="mt-3 grid grid-cols-1 sm:grid-cols-3 gap-2">${rows.join('')}</div>
          <div id="edit_${h.id}" class="hidden mt-3"></div>
        </div>`;
    }).join("");

    document.querySelectorAll('[data-edit]').forEach(btn=>{
      btn.addEventListener('click', ()=>{
        const id=Number(btn.getAttribute('data-edit'));
        const box=document.getElementById(`edit_${id}`);
        const hand=hands.find(x=>Number(x.id)===id);
        if(!hand) return;
        box.classList.toggle('hidden');
        if(box.classList.contains('hidden')) return;

        box.innerHTML = `<div class="rounded-3xl p-4 border border-white/10 bg-black/20" data-hand-id="${id}">
          <div class="font-semibold mb-2">El ${hand.hand_no} düzenle</div>
          <div class="editForm">${buildHandFormHTML(hand,true)}</div>
          <div class="mt-3 flex gap-2">
            <button data-save="${id}" class="flex-1 px-4 py-3 rounded-2xl bg-sky-600 active:bg-sky-500 font-semibold">Kaydet</button>
            <button data-cancel="${id}" class="px-4 py-3 rounded-2xl bg-white/5 active:bg-white/10 border border-white/10">Kapat</button>
          </div>
          <div id="editMsg_${id}" class="text-sm text-slate-300 mt-2"></div>
        </div>`;

        document.querySelector(`[data-cancel="${id}"]`).addEventListener('click', ()=>box.classList.add('hidden'));
        document.querySelector(`[data-save="${id}"]`).addEventListener('click', async ()=>{
          const wrap=box.querySelector(`[data-hand-id="${id}"]`);
          const payload=readFormPayload(wrap,true);
          const rr=await api('hands/update',{body:payload});
          if(!rr.ok){ document.getElementById(`editMsg_${id}`).textContent='Hata: '+(rr.data.error||'unknown'); return; }
          document.getElementById(`editMsg_${id}`).textContent='✅ Kaydedildi';
          await load();
        });
      });
    });
  }

  async function load(){
    $("msg").textContent='';
    const r=await api(`games/get&id=${gameId}`);
    if(!r.ok){ $("msg").textContent='Hata: '+(r.data.error||'unknown'); return; }
    game=r.data.game; hands=r.data.hands||[];
    $("title").textContent = (game.mode==="team") ? `${game.teamA_name} vs ${game.teamB_name}` : `Bireysel (${game.players_count} kişi)`;
    renderDealer(); renderTotals(); renderStatus(); renderMainForm(); renderHandsList();
    $("btnAdd").disabled = (game.status==="completed");
    $("btnAdd").classList.toggle('opacity-50', game.status==="completed");
  }

  document.addEventListener('DOMContentLoaded', ()=>{
    if(!gameId){ $("msg").textContent='Hata: id yok'; return; }
    $("rulesToggle").addEventListener('click', ()=> $("rulesBox").classList.toggle('hidden'));
    $("btnCancel")?.addEventListener("click", ()=>{ $("msg").textContent=""; renderMainForm(); });
    $("btnAdd").addEventListener('click', async ()=>{
      $("msg").textContent='';
      const payload=readFormPayload($("handForm"), false);
      const r=await api('hands/create',{body:payload});
      if(!r.ok){ $("msg").textContent='Hata: '+(r.data.error||'unknown'); return; }
      await load();
    });
    $("btnReload").addEventListener('click', load);
    loadRules();
    load();
  });
})(); 
