(function(){
  function $(id){ return document.getElementById(id); }
  function esc(s){
    s = (s===undefined || s===null) ? '' : String(s);
    return s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;').replace(/"/g,'&quot;').replace(/'/g,'&#039;');
  }
  function n(x, d){
    var v = Number(x);
    if (!isFinite(v)) v = 0;
    if (!d) return Math.round(v);
    return Number(v.toFixed(d));
  }
  function pct(x){
    var v = Math.round(Number(x)||0);
    if(v<0) v=0; if(v>100) v=100;
    return v;
  }

  function parseDT(s){
    if(!s) return null;
    return new Date(String(s).replace(' ', 'T') + 'Z');
  }
  function inRange(dt, range){
    if(!dt) return true;
    var now=new Date();
    if(range==='all') return true;
    if(range==='year') return dt.getUTCFullYear()===now.getUTCFullYear();
    if(range==='month') return dt.getUTCFullYear()===now.getUTCFullYear() && dt.getUTCMonth()===now.getUTCMonth();
    return true;
  }

  function setText(id, txt){ var el=$(id); if(el) el.textContent = txt; }
  function setWidth(id, w){ var el=$(id); if(el) el.style.width = w + '%'; }

  async function load(){
    var msgEl=$('msg'); if(msgEl) msgEl.textContent='';
    var range = ($('range') && $('range').value) ? $('range').value : 'all';

    // Games (completed only for stats page)
    var res = await api('games/list');
    if(!res.ok){
      if(msgEl) msgEl.textContent = 'Hata: ' + (res.data && res.data.error ? res.data.error : 'unknown');
      return;
    }

    var games = (res.data.games||[])
      .filter(function(g){ return g.status==='completed'; })
      .filter(function(g){ return inRange(parseDT(g.created_at), range); });

    var total = games.length;
    var teamTotal = 0;
    var soloTotal = 0;

    var matchups = {}; // key "A|||B" -> {A_wins,B_wins,total}
    function matchupKey(a,b){
      var A=String(a||''); var B=String(b||'');
      return (A<=B) ? (A+'|||'+B) : (B+'|||'+A);
    }

    games.forEach(function(g){
      if(g.mode==='team'){
        teamTotal++;
        var A = String(g.teamA_name||'Takım A');
        var B = String(g.teamB_name||'Takım B');
        var key = matchupKey(A,B);
        if(!matchups[key]) matchups[key]={A_wins:0,B_wins:0,total:0};
        var parts = key.split('|||');
        var kA = parts[0], kB = parts[1];
        var win = (g.winner==='A') ? A : ((g.winner==='B') ? B : null);
        if(win){
          if(win===kA) matchups[key].A_wins++;
          else if(win===kB) matchups[key].B_wins++;
        }
        matchups[key].total++;
      } else {
        soloTotal++;
      }
    });

    // KPIs
    setText('k_total', total);
    setText('k_total_sub', total ? '+4%' : '—');
    setText('k_team', teamTotal);
    setText('k_team_sub', teamTotal ? 'Aktif' : '—');
    setText('k_solo', soloTotal);
    setText('k_solo_sub', 'Solo');

    var teamPct = total ? (teamTotal/total)*100 : 0;
    var soloPct = total ? (soloTotal/total)*100 : 0;
    setWidth('k_total_bar', 60);
    setWidth('k_team_bar', Math.max(10, Math.min(100, teamPct||0)));
    setWidth('k_solo_bar', Math.max(10, Math.min(100, soloPct||0)));

    renderTopMatchup(matchups);

    // Player details (server-side)
    var dr = await api('stats/players&range=' + encodeURIComponent(range), {method:'GET'});
    if(dr.ok && dr.data && dr.data.ok){
      renderPlayerDetails(dr.data.players||[], dr.data.games_considered||0);
    } else {
      var err = (dr.data && dr.data.error) ? dr.data.error : 'unknown';
      var m = (dr.data && dr.data.message) ? dr.data.message : '';
      if($('playerDetailsMsg')) $('playerDetailsMsg').textContent = 'Oyuncu detayları yüklenemedi: ' + err + (m?(' • '+m):'');
      if($('playerDetails')) $('playerDetails').innerHTML = '';
    }
  }

  function renderTopMatchup(matchups){
    var box = $('matchupBox');
    if(!box) return;

    var mk = Object.keys(matchups||{}).map(function(key){
      var parts = key.split('|||');
      var A=parts[0], B=parts[1];
      var m=matchups[key];
      return {
        A:A,
        B:B,
        A_wins:n(m.A_wins||0),
        B_wins:n(m.B_wins||0),
        total:n(m.total||((m.A_wins||0)+(m.B_wins||0)))
      };
    }).sort(function(a,b){
      if(b.total!==a.total) return b.total-a.total;
      var ad = (b.A_wins+b.B_wins) - (a.A_wins+a.B_wins);
      if(ad!==0) return ad;
      return (a.A+' vs '+a.B).localeCompare(b.A+' vs '+b.B);
    });

    if(!mk.length){
      box.innerHTML = '<div class="text-sm text-slate-400">Henüz takım eşleşmesi yok.</div>';
      return;
    }

    var x = mk[0];
    var total = x.total || (x.A_wins + x.B_wins) || 0;
    var aPct = total ? Math.round((x.A_wins/total)*100) : 0;
    var bPct = total ? (100 - aPct) : 0;

    box.innerHTML = ''
      + '<div class="rounded-[2rem] border border-white/10 bg-black/20 p-6">'
      +   '<div class="grid grid-cols-3 items-start gap-4">'
      +     '<div>'
      +       '<div class="text-xl font-semibold">'+esc(x.A)+'</div>'
      +       '<div class="mt-2 flex items-end gap-3">'
      +         '<div class="text-4xl font-bold leading-none text-sky-200">'+x.A_wins+'</div>'
      +         '<div class="text-slate-400">(%'+aPct+')</div>'
      +       '</div>'
      +     '</div>'
      +     '<div class="flex items-center justify-center">'
      +       '<div class="rounded-xl px-3 py-1 bg-white/10 border border-white/10 text-sm font-semibold">VS</div>'
      +     '</div>'
      +     '<div class="text-right">'
      +       '<div class="text-xl font-semibold">'+esc(x.B)+'</div>'
      +       '<div class="mt-2 flex items-end justify-end gap-3">'
      +         '<div class="text-slate-400">(%'+bPct+')</div>'
      +         '<div class="text-4xl font-bold leading-none">'+x.B_wins+'</div>'
      +       '</div>'
      +     '</div>'
      +   '</div>'
      +   '<div class="mt-5 h-3 rounded-full bg-white/5 overflow-hidden border border-white/10">'
      +     '<div class="h-full bg-sky-500/80" style="width:'+aPct+'%"></div>'
      +   '</div>'
      +   '<div class="mt-3 text-center text-sm text-slate-400">Toplam '+total+' Karşılaşma</div>'
      + '</div>';
  }

  function playerCard(p){
    var name = p && p.name ? p.name : '';
    var wins = n(p ? p.wins : 0);
    var winRate = (p && p.win_rate!==undefined) ? Number(p.win_rate) : 0;
    if(!isFinite(winRate)) winRate = 0;

    var handsTotal = n(p ? p.hands_total : 0);
    var avgNet = (p && p.avg_hand_net!==undefined) ? n(p.avg_hand_net, 2) : 0;
    var netTotal = n(p ? p.net_points : 0);

    var baraj = n(p ? p.baraj_count : 0);
    var finished = n(p ? p.finished_count : 0);
    var teamFinishedHands = n(p ? p.team_finished_hands : 0);

    var teamLabel = (p && (p.team_name || p.primary_team)) ? String(p.team_name || p.primary_team) : '';

    var pInt = pct(winRate);
    var donut = 'background: conic-gradient(rgba(59,130,246,.9) '+pInt+'%, rgba(255,255,255,.10) 0);';

    return ''
      + '<div class="glass rounded-[2.25rem] p-5">'
      +   '<div class="flex items-start justify-between gap-3">'
      +     '<div>'
      +       '<div class="text-lg font-semibold">'+esc(name)+'</div>'
      +       (teamLabel ? '<div class="mt-1 text-[11px] tracking-[0.14em] text-slate-500">'+esc(teamLabel)+'</div>' : '<div class="mt-1 text-[11px] tracking-[0.14em] text-slate-500">&nbsp;</div>')
      +       '<div class="mt-2 text-sm text-emerald-300"><span class="font-semibold">'+wins+'</span> Galibiyet</div>'
      +     '</div>'
      +     '<div class="h-12 w-12 rounded-full p-[3px]" style="'+donut+'">'
      +       '<div class="h-full w-full rounded-full bg-slate-950/70 border border-white/10 flex items-center justify-center text-xs font-semibold">'+pInt+'%</div>'
      +     '</div>'
      +   '</div>'

      +   '<div class="mt-5 space-y-2">'
      +     metricRow('El Sayısı', handsTotal)
      +     metricRow('Ort. El (Net)', avgNet)
      +     metricRow('Toplam Net', '<span class="text-sky-300 font-semibold">'+netTotal+'</span>')
      +   '</div>'

      +   '<div class="mt-4 pt-4 border-t border-white/10 grid grid-cols-3 gap-2 text-center">'
      +     smallStat('BARAJ', baraj)
      +     smallStat('BİTİRME', finished)
      +     smallStat('TAKIM B.', teamFinishedHands)
      +   '</div>'
      + '</div>';
  }

  function metricRow(label, valueHtml){
    return ''
      + '<div class="flex items-center justify-between rounded-2xl px-4 py-3 bg-white/5 border border-white/10">'
      +   '<div class="text-sm text-slate-300">'+esc(label)+'</div>'
      +   '<div class="text-sm font-semibold text-slate-100">'+valueHtml+'</div>'
      + '</div>';
  }

  function smallStat(label, value){
    return ''
      + '<div>'
      +   '<div class="text-[11px] tracking-[0.14em] text-slate-500">'+esc(label)+'</div>'
      +   '<div class="mt-1 text-lg font-semibold">'+esc(value)+'</div>'
      + '</div>';
  }

  function renderPlayerDetails(players, gamesConsidered){
    var box = $('playerDetails');
    var msg = $('playerDetailsMsg');
    if(!box || !msg) return;

    if(!players || !players.length){
      box.innerHTML='';
      msg.textContent = gamesConsidered ? 'Bu aralıkta oyuncu detayı yok.' : 'Bu aralıkta oyun yok.';
      return;
    }

    // Sort: higher win_rate first, then wins, then name
    players = players.slice().sort(function(a,b){
      var ar = Number(a.win_rate||0), br = Number(b.win_rate||0);
      if(br!==ar) return br-ar;
      var aw = Number(a.wins||0), bw = Number(b.wins||0);
      if(bw!==aw) return bw-aw;
      return String(a.name||'').localeCompare(String(b.name||''));
    });

    box.innerHTML = players.map(playerCard).join('');
    msg.textContent = players.length + ' oyuncu • ' + (gamesConsidered||0) + ' oyun tarandı';
  }

  document.addEventListener('DOMContentLoaded', function(){
    var rangeEl=$('range');
    if(rangeEl) rangeEl.addEventListener('change', load);
    load();
  });
})();
