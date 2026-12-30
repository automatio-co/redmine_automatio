document.addEventListener('DOMContentLoaded', () => {
  const box = document.getElementById('automatio');
  if (!box) return;
  const find = (name) => box.querySelector(name);
  const form = find('.automatio-form');
  const state = find('.automatio-state');
  const answer = find('.automatio-answer');
  const text = find('#automatio-text');
  const withIssue = find('#automatio-with');
  const words = JSON.parse(box.dataset.words);
  // The job is remembered in this tab until its answer is closed, so that a reload goes on with it.
  const place = `automatio-${box.dataset.issue}`;
  const LONGEST = 45 * 60 * 1000;
  let comment = '';
  // One id per question: pressing the button again after a lost answer does not start a second job.
  let intent = null;

  const say = (message, error = false) => {
    state.textContent = message;
    state.classList.toggle('error', error);
  };
  const busy = (on) => form.querySelectorAll('button').forEach((button) => { button.disabled = on; });
  const wait = (seconds) => new Promise((done) => { setTimeout(done, seconds * 1000); });

  async function post(address, data) {
    const response = await fetch(address, {
      method: 'POST',
      headers: { 'X-CSRF-Token': document.querySelector('meta[name=csrf-token]')?.content || '', Accept: 'application/json' },
      body: new URLSearchParams(data),
    });
    if (!response.ok) throw new Error(response.status);
    return response.json();
  }

  async function follow({ ref, since }, pause = 4) {
    busy(true);
    say(words.working);
    let lost = 0;
    while (Date.now() - since < LONGEST) {
      await wait(pause);
      pause = Date.now() - since < 60000 ? 4 : 10;
      let look;
      try {
        look = await post(box.dataset.look, { ref });
      } catch {
        look = { error: words.offline, again: true };
      }
      if (look.running) {
        lost = 0;
      } else if (look.error && look.again && ++lost < 5) {
        // It may pass by itself.
      } else {
        if (!look.html && !look.again) sessionStorage.removeItem(place);
        return end(look);
      }
    }
    sessionStorage.removeItem(place);
    return end({ error: words.long });
  }

  function end(look) {
    busy(false);
    intent = null;
    say(look.error || look.message || '', Boolean(look.error));
    if (look.html) {
      comment = look.comment;
      answer.querySelector('.wiki').innerHTML = look.html; // Cleaned by Redmine's own text formatter.
      answer.hidden = false;
    }
  }

  find('.automatio-open').addEventListener('click', (event) => {
    event.preventDefault();
    form.hidden = !form.hidden;
    if (!form.hidden) text.focus();
  });
  text.addEventListener('input', () => { intent = null; });
  form.addEventListener('submit', async (event) => {
    event.preventDefault();
    answer.hidden = true;
    busy(true);
    say(words.working);
    intent ??= [...crypto.getRandomValues(new Uint8Array(16))].map((n) => n.toString(16).padStart(2, '0')).join('');
    let started;
    try {
      started = await post(box.dataset.ask, { intent, text: text.value, kind: event.submitter?.value || 'research', with_issue: withIssue.checked ? '1' : '0' });
    } catch {
      started = { error: words.offline };
    }
    if (started.error) {
      busy(false);
      return say(started.error, true);
    }
    const job = { ref: started.ref, since: Date.now() };
    sessionStorage.setItem(place, JSON.stringify(job));
    return follow(job);
  });
  find('.automatio-close').addEventListener('click', () => {
    sessionStorage.removeItem(place);
    answer.hidden = true;
    say('');
  });
  find('.automatio-comment')?.addEventListener('click', () => {
    const notes = document.getElementById('issue_notes');
    notes.value = notes.value ? `${notes.value}\n\n${comment}` : comment;
    window.showAndScrollTo('update', 'issue_notes'); // Redmine's own "Edit" does the same.
  });

  const running = sessionStorage.getItem(place);
  if (running) {
    form.hidden = false;
    follow(JSON.parse(running), 0);
  }
});
