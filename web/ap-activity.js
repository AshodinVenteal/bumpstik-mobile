(() => {
  const style = document.createElement('style');
  style.textContent = `
    #ap-activity-button{position:fixed;top:max(4px,env(safe-area-inset-top));right:12px;z-index:20;min-height:48px;padding:6px 12px;border:2px solid #879abd;border-radius:8px;background:#d4e3ff;color:#13203b;font:700 16px system-ui;touch-action:manipulation}
    #ap-activity-button small{display:block;font-size:12px;line-height:1.2;margin-top:2px}
    #ap-activity-panel{position:fixed;inset:0;z-index:1000;background:#101827;color:#edf3ff;overflow:auto;overscroll-behavior:contain;touch-action:pan-y;font:16px/1.45 system-ui;padding:max(16px,env(safe-area-inset-top)) 16px max(24px,env(safe-area-inset-bottom));box-sizing:border-box}
    #ap-activity-panel [hidden],#ap-activity-button[hidden],#ap-activity-panel[hidden]{display:none!important}
    #ap-activity-panel header,#ap-activity-panel nav{display:flex;gap:8px;align-items:center;flex-wrap:wrap}
    #ap-activity-panel header{justify-content:space-between}#ap-activity-panel h1{font-size:24px;margin:0}
    #ap-activity-panel button{font:inherit;min-height:48px;padding:10px 16px;border:1px solid #8092b2;border-radius:6px;background:#24334e;color:#edf3ff;touch-action:manipulation}
    #ap-activity-panel button[aria-selected=true]{background:#d4e3ff;color:#13203b;font-weight:700}
    #ap-activity-panel section{max-width:900px;margin:auto}#ap-activity-panel ol{list-style:none;padding:0}
    #ap-activity-panel li{background:#1c2940;border:1px solid #354662;border-radius:8px;margin:12px 0;padding:14px;overflow-wrap:anywhere}
    #ap-activity-panel li strong{display:block;font-size:18px;margin:5px 0}#ap-activity-panel small{color:#b6c7e2}
    #ap-activity-panel [data-classification=progression]{--item-color:#d6a3ff}
    #ap-activity-panel [data-classification=useful]{--item-color:#76d6ff}
    #ap-activity-panel [data-classification=trap]{--item-color:#ff9aa9}
    #ap-activity-panel [data-classification=filler]{--item-color:#c4cbd8}
    #ap-activity-panel [data-classification=check],#ap-activity-panel [data-classification=unknown]{--item-color:#b6c7e2}
    #ap-activity-panel li{border-left:5px solid var(--item-color)}
    #ap-activity-panel li strong,#ap-activity-panel .ap-classification{color:var(--item-color)}
    #ap-activity-panel .ap-classification{display:inline-block;font-size:13px;font-weight:700;margin-right:12px}
    #ap-activity-panel .ap-legend{display:flex;gap:8px 16px;flex-wrap:wrap;margin:16px 0}
    #ap-activity-panel .ap-kind{font-size:13px;font-weight:bold;text-transform:uppercase;letter-spacing:.04em;color:#a8d6ff}
    #ap-activity-panel p{color:#c5d0e3}#ap-activity-panel time{float:right;font-size:13px;color:#b6c7e2}
    #ap-check-progress{margin:16px 0;padding:14px;background:#1c2940;border:1px solid #536b90;border-radius:8px}
    #ap-check-progress strong{font-size:28px;color:#edf3ff}
    #ap-check-progress progress{display:block;width:100%;height:14px;margin:10px 0;accent-color:#9dc8ff}
    #ap-check-progress p{margin:4px 0 0;font-size:14px}
    #ap-save-controls{display:flex;align-items:center;gap:12px;margin:12px 0}
    #ap-save-controls p{margin:0;font-size:14px}#ap-save-controls button{flex-shrink:0}
    #ap-task-list li{--item-color:#a7ccff}
    #ap-task-list li[data-complete=true]{--item-color:#9ee6b2}
    #ap-task-list li[data-complete=true] progress{accent-color:#9ee6b2}
    #ap-task-list p{margin:8px 0}#ap-task-list progress{display:block;width:100%;height:14px;accent-color:#9dc8ff;margin:10px 0}
    #ap-task-list .ap-task-status{font-weight:700;color:var(--item-color)}
    #ap-task-list .ap-task-targets{display:flex;gap:8px;flex-wrap:wrap;margin-top:10px}
    #ap-task-list .ap-task-targets span{padding:6px 10px;border:1px solid #71829f;border-radius:6px;background:#142038}
    #ap-task-list .ap-task-targets [data-complete=true]{border-color:#9ee6b2;color:#9ee6b2}
    #ap-task-list .ap-task-targets [aria-current=step]{border-color:#c2ddff;color:#c2ddff;font-weight:700}
    #ap-activity-panel :focus-visible,#ap-activity-button:focus-visible{outline:3px solid #ffd37a;outline-offset:3px}
  `;
  document.head.append(style);
  const launch = document.createElement('button');
  launch.id = 'ap-activity-button';
  launch.innerHTML = 'AP Activity<small id="ap-checks-badge">Waiting for AP…</small>';
  launch.hidden = true;
  launch.setAttribute('aria-haspopup', 'dialog');
  const panel = document.createElement('div');
  panel.id = 'ap-activity-panel';
  panel.hidden = true;
  panel.setAttribute('role', 'dialog');
  panel.setAttribute('aria-modal', 'true');
  panel.setAttribute('aria-labelledby', 'ap-activity-title');
  panel.innerHTML = `<section><header><h1 id="ap-activity-title">AP Activity</h1><button type="button" id="ap-activity-close">Back to game</button></header>
    <p id="ap-activity-slot"></p>
    <div id="ap-save-controls"><button type="button" id="ap-save-now">Save now</button><p id="ap-save-status" role="status" aria-live="polite">Waiting for a checkpoint…</p></div>
    <p><small>Autosaves after completed moves and AP updates, on this browser and device. Refreshing during a move restores the last saved turn. Reconnect to the same room and slot to resume.</small></p>
    <div id="ap-check-progress" role="status" aria-live="polite"><strong id="ap-checks-remaining">—</strong> checks left
      <progress id="ap-checks-bar" aria-label="Checks sent or confirmed by AP" max="1" value="0"></progress>
      <p id="ap-checks-detail">Waiting for room check totals.</p></div>
    <nav role="tablist" aria-label="Game information"><button role="tab" data-filter="tasks" aria-selected="false">Level Tasks</button><button role="tab" data-filter="all" aria-selected="true">All</button><button role="tab" data-filter="sent" aria-selected="false">Sent</button><button role="tab" data-filter="received" aria-selected="false">Received</button></nav>
    <div id="ap-tasks-view" hidden><h2 id="ap-tasks-heading">Level Tasks</h2><p id="ap-tasks-summary" role="status" aria-live="polite"></p><p id="ap-tasks-help"></p><ol id="ap-task-list"></ol></div>
    <div id="ap-log-view">
    <div class="ap-legend" aria-label="Item classifications"><span class="ap-classification" data-classification="progression">● Progression</span><span class="ap-classification" data-classification="useful">● Useful</span><span class="ap-classification" data-classification="trap">● Trap</span><span class="ap-classification" data-classification="filler">● Filler</span></div>
    <p id="ap-activity-summary" role="status" aria-live="polite"></p>
    <ol id="ap-activity-list"></ol>
    <p id="ap-activity-empty">No activity yet.</p>
    <p><small>Saved in this browser for this room and slot (up to 1,000 entries). Times show when this browser first observed each entry. Sent history is restored from AP’s completed checks; received history is replayed by AP. Submitted checks are listed separately from confirmed item sends.</small></p></div></section>`;
  document.body.append(launch, panel);
  // Prevent touches in the log from reaching OpenFL's window input handlers.
  for (const type of ['mousedown', 'mouseup', 'click', 'touchstart', 'touchend', 'touchmove', 'pointerdown', 'pointerup'])
    panel.addEventListener(type, event => event.stopPropagation());
  let scope = '', rows = new Map(), filter = 'all', taskState = null;
  const list = panel.querySelector('#ap-activity-list');
  const tabs = [...panel.querySelectorAll('[role=tab]')];
  function close() {panel.hidden = true; launch.focus();}
  launch.addEventListener('click', event => {event.stopPropagation();panel.hidden = false;render();panel.querySelector('#ap-activity-close').focus();});
  window.addEventListener('bumpstik-show-tasks', () => {
    if (launch.hidden) return;
    filter = 'tasks';panel.hidden = false;panel.scrollTop = 0;render();panel.querySelector('#ap-activity-close').focus();
  });
  panel.querySelector('#ap-activity-close').addEventListener('click', close);
  panel.querySelector('#ap-save-now').addEventListener('click', () => {
    panel.querySelector('#ap-save-status').textContent = 'Saving…';
    window.dispatchEvent(new CustomEvent('bumpstik-save-game'));
  });
  panel.addEventListener('keydown', event => {
    event.stopPropagation();
    if (event.key === 'Escape') {event.preventDefault();close();}
    if (event.key === 'Tab') {
      const focusable = [...panel.querySelectorAll('button')].filter(button => button.tabIndex >= 0);
      if (event.shiftKey && document.activeElement === focusable[0]) {event.preventDefault();focusable.at(-1).focus();}
      else if (!event.shiftKey && document.activeElement === focusable.at(-1)) {event.preventDefault();focusable[0].focus();}
    }
  });
  for (const tab of tabs) {
    tab.addEventListener('click', () => {filter = tab.dataset.filter;render();});
    tab.addEventListener('keydown', event => {
      if (!['ArrowLeft', 'ArrowRight', 'Home', 'End'].includes(event.key)) return;
      event.preventDefault();
      const index = tabs.indexOf(tab);
      const next = event.key === 'Home' ? 0 : event.key === 'End' ? tabs.length - 1 : (index + (event.key === 'ArrowRight' ? 1 : tabs.length - 1)) % tabs.length;
      filter = tabs[next].dataset.filter;render();tabs[next].focus();
    });
  }
  function renderTasks() {
    const target = panel.querySelector('#ap-task-list');
    target.replaceChildren();
    const tasks = taskState?.rows || [];
    const won = taskState?.won === true;
    panel.querySelector('#ap-tasks-heading').textContent = won ? 'All five levels complete!' : taskState ? `Level ${taskState.level} Tasks` : 'Level Tasks';
    const completed = tasks.filter(task => task.complete).length;
    const left = tasks.reduce((sum,task) => sum + Math.max(0, task.goals.length-task.completedGoals),0);
    panel.querySelector('#ap-tasks-summary').textContent = !taskState ? 'Waiting for the current level…' : won ? 'You have completed your Archipelago goal.' : `${completed} / ${tasks.length} tasks complete · ${left} targets left`;
    panel.querySelector('#ap-tasks-help').textContent = !taskState || won ? '' : completed === tasks.length ? 'All tasks complete! The game advances after the level-clear animation.' : `Complete every target below to ${taskState.level < 5 ? 'reach Level '+(taskState.level+1) : 'finish the game'}. The game advances automatically. Task Advances from the game controls can complete one target on a selected task.`;
    for (const task of tasks) {
      const li = document.createElement('li');li.dataset.complete = String(task.complete);
      const title = document.createElement('strong');title.textContent = task.title;
      const description = document.createElement('p');description.textContent = task.description;
      const status = document.createElement('p');status.className = 'ap-task-status';
      status.textContent = task.complete ? 'Complete ✓' : `${task.current.toLocaleString()} / ${task.goal.toLocaleString()} · Target ${task.completedGoals+1} of ${task.goals.length}`;
      const bar = document.createElement('progress');bar.max = Math.max(1,task.goal);bar.value = task.complete ? bar.max : Math.max(0,Math.min(task.current,task.goal));bar.setAttribute('aria-label',task.title+' current target');
      const stages = document.createElement('div');stages.className = 'ap-task-targets';stages.setAttribute('role','list');stages.setAttribute('aria-label','All target stages');
      task.goals.forEach((goal,index) => {
        const stage = document.createElement('span');stage.setAttribute('role','listitem');stage.dataset.complete = String(index < task.completedGoals);
        const next = !task.complete && index === task.completedGoals;
        if (next) stage.setAttribute('aria-current','step');
        stage.textContent = `${index < task.completedGoals ? '✓ ' : next ? 'Next: ' : ''}${goal.toLocaleString()}`;
        stages.append(stage);
      });
      li.append(title,description,status,bar,stages);target.append(li);
    }
  }
  function render() {
    for (const tab of tabs) {
      tab.setAttribute('aria-selected', String(tab.dataset.filter === filter));
      tab.tabIndex = tab.dataset.filter === filter ? 0 : -1;
    }
    panel.querySelector('#ap-tasks-view').hidden = filter !== 'tasks';
    panel.querySelector('#ap-log-view').hidden = filter === 'tasks';
    panel.querySelector('#ap-check-progress').hidden = filter === 'tasks';
    panel.querySelector('#ap-activity-title').textContent = filter === 'tasks' ? 'Level Tasks' : 'AP Activity';
    if (filter === 'tasks') {renderTasks();return;}
    const all = [...rows.values()].sort((a, b) => b.time - a.time || b.key.localeCompare(a.key));
    const shown = all.filter(row => filter === 'all' || (filter === 'sent' ? row.kind === 'sent' || row.kind === 'check' : row.kind === 'received'));
    panel.querySelector('#ap-activity-summary').textContent = `${all.filter(r => r.kind === 'sent').length} items sent · ${all.filter(r => r.kind === 'received').length} received · ${all.filter(r => r.kind === 'check').length} checks logged`;
    const fragment = document.createDocumentFragment();
    for (const row of shown) {
      const li = document.createElement('li');
      const category = ['progression','useful','trap','filler','check'].includes(row.classification) ? row.classification : 'unknown';
      li.dataset.classification = category;
      const kind = document.createElement('span');kind.className = 'ap-kind';
      kind.textContent = row.kind === 'check' ? 'Check' : row.kind === 'sent' ? 'Sent item' : 'Received item';
      const time = document.createElement('time');
      const date = new Date(row.time);time.dateTime = date.toISOString();time.textContent = date.toLocaleTimeString([], {hour:'2-digit',minute:'2-digit'});time.title = date.toLocaleString();
      const title = document.createElement('strong');title.textContent = row.text;
      const detail = document.createElement('small');detail.textContent = row.detail;
      const classification = document.createElement('span');classification.className = 'ap-classification';
      classification.textContent = category === 'unknown' ? 'Classification pending' : category[0].toUpperCase() + category.slice(1);
      li.append(kind, time, title);
      if (row.kind !== 'check') li.append(classification);
      li.append(detail);fragment.append(li);
    }
    list.replaceChildren(fragment);
    panel.querySelector('#ap-activity-empty').hidden = shown.length !== 0;
    panel.querySelector('#ap-activity-empty').textContent = filter === 'all' ? 'No activity yet. Received items and checks will appear here as AP reports them.' : `No ${filter} activity logged yet.`;
  }
  window.addEventListener('bumpstik-ap-activity', event => {
    const data = event.detail;
    taskState = data.tasks || null;
    const save = data.save;
    const savedTime = save?.time ? new Date(save.time).toLocaleTimeString() : null;
    panel.querySelector('#ap-save-status').textContent = save?.status === 'saved'
      ? `Saved on this device at ${savedTime}.`
      : save?.status === 'error' ? 'Could not save in this browser. Keep this page open and try Save now.'
      : `Waiting for the current move to finish.${savedTime ? ' Last saved at '+savedTime+'.' : ''}`;
    const progress = data.progress;
    const known = progress?.known === true;
    const badge = known ? `${progress.remaining} checks left` : 'Waiting for AP…';
    launch.querySelector('small').textContent = badge;
    launch.setAttribute('aria-label', `AP Activity, ${badge}`);
    panel.querySelector('#ap-checks-remaining').textContent = known ? progress.remaining : '—';
    panel.querySelector('#ap-checks-bar').max = known ? Math.max(1, progress.total) : 1;
    const submitted = known ? (progress.submitted || 0) : 0;
    panel.querySelector('#ap-checks-bar').value = known ? progress.confirmed + submitted : 0;
    panel.querySelector('#ap-checks-detail').textContent = known
      ? `${progress.confirmed} / ${progress.total} confirmed by AP${submitted ? ` · ${submitted} sent, awaiting confirmation` : ''} · ${progress.unfinished} unfinished · ${progress.pending} waiting to sync${progress.connected ? '' : ' · Offline: last known totals'}`
      : 'Waiting for room check totals.';
    if (scope !== data.scope) {
      scope = data.scope;rows = new Map();
      try {
        const stored = JSON.parse(localStorage.getItem('bumpstik-ap-activity:' + scope) || '[]');
        if (Array.isArray(stored)) for (const row of stored)
          if (typeof row.key === 'string' && ['check','sent','received'].includes(row.kind) && Number.isFinite(row.time)) rows.set(row.key, row);
      } catch {}
    }
    for (const row of data.rows) {
      const previous = rows.get(row.key);
      rows.set(row.key, {...row, time:previous?.time ?? row.time,
        text:previous && /^(Item|Location) #/.test(row.text) ? previous.text : row.text});
    }
    const retained = [...rows.values()].sort((a,b) => b.time-a.time).slice(0,1000);
    rows = new Map(retained.map(row => [row.key,row]));
    try {localStorage.setItem('bumpstik-ap-activity:' + scope, JSON.stringify(retained));} catch {}
    launch.hidden = !data.visible;
    if (!data.visible) panel.hidden = true;
    panel.querySelector('#ap-activity-slot').textContent = 'Player: ' + data.slot;
    if (!panel.hidden) render();
  });
})();
