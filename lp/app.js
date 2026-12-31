{
  // アカウントができたら、ここに名前（@なし）を入れる。空のあいだは「準備中」のまま
  const ACCOUNT = { x: '', instagram: '' };

  const $ = s => document.querySelector(s), $$ = s => [...document.querySelectorAll(s)];
  const calm = matchMedia('(prefers-reduced-motion:reduce)').matches;
  const { animate, inView } = window.Motion ?? {};
  const spring = (el, to, o = {}) => !calm && animate?.(el, to, { type: 'spring', stiffness: 420, damping: 14, ...o });
  const pick = a => a[Math.floor(Math.random() * a.length)];

  const links = [
    ACCOUNT.x && ['https://x.com/' + ACCOUNT.x, 'X で続きを見る'],
    ACCOUNT.instagram && ['https://www.instagram.com/' + ACCOUNT.instagram + '/', 'Instagram で3匹を見る'],
  ].filter(Boolean);
  if (links.length) $$('[data-cta]').forEach(box =>
    box.replaceChildren(...links.map(([href, text]) => Object.assign(document.createElement('a'), { href, textContent: text }))));

  // ───── 小物（昼と夜の2枚重ね）、窓、雪 ─────
  const pic = (src, cls = '') => Object.assign(new Image(), { src, alt: '', className: cls });
  // ランプは夜も灯っているので、昼の絵のまま
  $$('[data-prop]').forEach(el => el.append(...(el.dataset.prop === 'lamp' ? ['day'] : ['day', 'night']).map(t => pic(`img/${el.dataset.prop}-${t}.webp`))));
  const VIEWS = ['ny', 'hawaii', 'greece'];
  let view = 0;
  const showView = i => {
    view = i % VIEWS.length;
    let s = $(`#view [data-v="${VIEWS[view]}"]`);
    if (!s) {
      s = document.createElement('span');
      s.dataset.v = VIEWS[view];
      s.append(pic(`img/win-${VIEWS[view]}-day.webp`), pic(`img/win-${VIEWS[view]}-night.webp`, 'night'));
      $('#view').append(s);
      s.offsetWidth;
    }
    $$('#view span').forEach(e => e.classList.toggle('on', e === s));
  };
  showView(0);
  $('#window').onclick = () => showView(view + 1);
  $('#snow').innerHTML = Array.from({ length: 26 }, (_, i) =>
    `<i style="left:${(i * 37) % 100}%;--d:${4 + i % 4 * 2}px;--t:${4 + i % 5}s;--w:-${(i * 1.7) % 8}s"></i>`).join('');

  // ───── 3匹：動画の上半分が色、下半分が透け具合。WebGL で重ねる ─────
  const VOICE = {
    torobi: { idle: ['ぬくぬく〜', 'ひなたぼっこ さいこう'], sleep: ['むにゃ… おやすみ'], cold: ['ちょっと さむい…'], hot: ['あつ〜い…', 'ひかげ どこ〜'], tap: ['えへへ', 'もっと なでて〜', 'くすぐったい〜'], feed: ['もぐもぐ… おいしい〜'] },
    kasure: { idle: ['…ふふ。いい日', 'しずかで すき'], cold: ['…さむ'], hot: ['…あつい'], night: ['…夜は わたしの時間', '…ふふ。いい夜'], tap: ['…なに？', '…べつに、いいけど', '…ふふ'], feed: ['…もぐ。わるくない'] },
    oboro: { idle: ['ふわふわ おさんぽ'], cold: ['ひんやり…'], hot: ['とけちゃう〜'], night: ['おつきさま きれい'], tap: ['ふわっ', 'うふふ', 'もっと〜'], feed: ['ぺろぺろ… あまい'] },
  };
  const files = new Map();
  // 同じ場所から読んだ印がないと WebGL に渡せないので、いったん blob にする
  const file = src => files.get(src) ?? files.set(src, fetch(src).then(r => { if (!r.ok) throw r.status; return r.blob(); }).then(b => URL.createObjectURL(b)).catch(e => { files.delete(src); throw e; })).get(src);

  const VS = 'attribute vec2 p;varying vec2 v;void main(){v=vec2(p.x+1.,1.-p.y)*.5;gl_Position=vec4(p,0.,1.);}';
  const FS = `precision mediump float;varying vec2 v;uniform sampler2D t;uniform vec3 k;
    void main(){float y=clamp(v.y,.002,.998)*.5;vec3 c=texture2D(t,vec2(v.x,y)).rgb;float a=texture2D(t,vec2(v.x,y+.5)).g;
    a=smoothstep(.02,.98,a);gl_FragColor=vec4(min(c,vec3(a))*k,a);}`;
  let dark = 0; // 夜の濃さ。0〜1
  const actors = [];

  class Actor {
    constructor(el) {
      this.el = el; this.name = el.dataset.actor; this.hero = el.dataset.role === 'hero';
      this.still = pic(`actors/${this.name}-idle.webp`);
      this.canvas = Object.assign(document.createElement('canvas'), { width: 560, height: 560 });
      this.body = Object.assign(document.createElement('div'), { className: 'body' });
      this.body.append(this.still, this.canvas);
      this.bubble = Object.assign(document.createElement('div'), { className: 'bubble' });
      const hit = Object.assign(document.createElement('button'), { type: 'button', ariaLabel: { torobi: 'とろび', kasure: 'かすれ', oboro: 'おぼろ' }[this.name] + 'をなでる' });
      hit.onclick = () => this.pet();
      el.append(this.body, hit, this.bubble);
      this.base = 'idle'; this.turn = 0; this.seen = false; this.last = -1;
      actors.push(this);
      new IntersectionObserver(([e]) => {
        this.seen = e.isIntersecting;
        if (!this.seen) return this.cur?.pause();
        if (!this.gl && !calm) this.start();
        else this.cur?.play().catch(() => {});
      }, { rootMargin: '120px' }).observe(el);
    }
    start() {
      const gl = this.gl = this.canvas.getContext('webgl', { premultipliedAlpha: true, alpha: true });
      if (!gl) return;
      const pr = gl.createProgram();
      for (const [t, s] of [[gl.VERTEX_SHADER, VS], [gl.FRAGMENT_SHADER, FS]]) { const o = gl.createShader(t); gl.shaderSource(o, s); gl.compileShader(o); gl.attachShader(pr, o); }
      gl.linkProgram(pr); gl.useProgram(pr);
      gl.bindBuffer(gl.ARRAY_BUFFER, gl.createBuffer());
      gl.bufferData(gl.ARRAY_BUFFER, new Float32Array([-1, -1, 1, -1, -1, 1, 1, 1]), gl.STATIC_DRAW);
      gl.enableVertexAttribArray(0); gl.bindAttribLocation(pr, 0, 'p');
      const loc = gl.getAttribLocation(pr, 'p'); gl.enableVertexAttribArray(loc); gl.vertexAttribPointer(loc, 2, gl.FLOAT, false, 0, 0);
      gl.bindTexture(gl.TEXTURE_2D, gl.createTexture());
      for (const [k, x] of [[gl.TEXTURE_MIN_FILTER, gl.LINEAR], [gl.TEXTURE_MAG_FILTER, gl.LINEAR], [gl.TEXTURE_WRAP_S, gl.CLAMP_TO_EDGE], [gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE]]) gl.texParameteri(gl.TEXTURE_2D, k, x);
      this.tint = gl.getUniformLocation(pr, 'k');
      this.pair = [0, 1].map(() => Object.assign(document.createElement('video'), { muted: true, playsInline: true, preload: 'auto' }));
      this.play(this.base);
    }
    // 次の動画の最初のコマが描けるまで、いまの動画を映し続ける
    async play(clip, once = false) {
      this.clip = clip;
      if (!this.gl) return this.fallback();
      const turn = ++this.turn, next = this.pair[this.cur === this.pair[0] ? 1 : 0];
      try {
        const src = await file(`actors/${this.name}-${clip}.mp4`);
        if (turn !== this.turn) return;
        next.src = src; next.loop = !once;
        next.onended = once ? () => turn === this.turn && this.play(this.base) : null;
        await next.play();
        if (turn !== this.turn) return;
        const old = this.cur;
        this.cur = next; this.last = -1; old?.pause();
        if (!this.seen) next.pause();
      } catch (e) { if (turn === this.turn && !this.cur) this.fallback(); }
    }
    fallback() {
      const c = ['cold', 'hot', 'sleep'].includes(this.clip) ? this.clip : 'idle';
      this.still.src = `actors/${this.name}-${c}.webp`;
    }
    draw() {
      const v = this.cur;
      if (!this.seen || !v || v.readyState < 2) return;
      const d = this.hero ? dark : 0;
      if (v.currentTime === this.last && d === this.lastDark) return;
      this.last = v.currentTime; this.lastDark = d;
      const gl = this.gl;
      try { gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGB, gl.RGB, gl.UNSIGNED_BYTE, v); } catch { return; }
      gl.uniform3f(this.tint, 1 - d * .2, 1 - d * .24, 1 - d * .06);
      gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
      this.el.classList.add('live');
    }
    say(kind) {
      this.bubble.textContent = pick(VOICE[this.name][kind] ?? VOICE[this.name].idle);
      clearTimeout(this.hush);
      this.bubble.style.opacity = 1;
      spring(this.bubble, { scale: [.6, 1] }, { stiffness: 600, damping: 18 });
      this.hush = setTimeout(() => { this.bubble.style.opacity = 0; }, 2000);
    }
    squish() { spring(this.body, { scaleX: [1.07, 1], scaleY: [.9, 1] }); }
    pet() { this.squish(); this.say('tap'); this.play(this.next = this.next === 'tap' ? this.joy : 'tap', true); }
    // おぼろの cheer は壁に張りつく絵で、枝の上では浮くので使わない
    get joy() { return this.name === 'oboro' ? 'tap' : 'cheer'; }
    feed() { this.squish(); this.say('feed'); this.play('feed', true); }
    set(base) { if (base === this.base) return; this.base = base; this.play(base); }
  }
  $$('[data-actor]').forEach(el => new Actor(el));
  const hero = actors.filter(a => a.hero);
  $$('[data-feed]').forEach(b => { b.onclick = () => actors.find(a => !a.hero && a.name === b.dataset.feed).feed(); });

  // ───── 温度のつまみ。これ1つで場面が変わる ─────
  const top = $('.hero'), temp = $('#temp'), deg = $('#deg'), mood = $('#mood'), lampBtn = $('#night');
  let zone = 'ok', night = false, touched = false, settle;
  const zoneOf = t => t < 20 ? 'cold' : t > 26 ? 'hot' : 'ok';
  deg.format = { minimumFractionDigits: 1, maximumFractionDigits: 1 };
  deg.locales = 'ja-JP';
  const label = () => { mood.textContent = { cold: 'ちょっと さむいかも', hot: 'ちょっと あついかも', ok: night ? '夜も ぬくぬく' : 'みんな ぬくぬく' }[zone]; };
  const pose = () => hero.forEach(a => a.set(zone !== 'ok' ? zone : night && a.name === 'torobi' ? 'sleep' : 'idle'));
  const show = () => {
    const t = +temp.value, z = zoneOf(t);
    deg.update ? deg.update(t) : deg.textContent = t.toFixed(1);
    temp.setAttribute('aria-valuetext', t.toFixed(1) + '℃');
    // 境目を越えたら、すぐ半分まで変える。あとは離れたぶんだけ濃く
    top.style.setProperty('--cold', t < 20 ? Math.min(1, .5 + (20 - t) / 8) : Math.max(0, (21 - t) * .3));
    top.style.setProperty('--hot', t > 26 ? Math.min(1, .5 + (t - 26) / 8) : Math.max(0, (t - 25) * .3));
    temp.style.setProperty('--tc', { cold: '#5AA5EC', hot: '#EE5530', ok: '#5DBB3F' }[z]);
    if (z === zone) return;
    zone = z; label();
    clearTimeout(settle);
    settle = setTimeout(() => {
      pose();
      if (zone === 'ok') hero.forEach(a => a.base !== 'sleep' && a.play(a.joy, true));
      const who = pick(hero.filter(a => a.base !== 'sleep'));
      who.say(night && who.base === 'idle' ? 'night' : who.base);
    }, 90);
  };
  temp.addEventListener('input', () => { touch(); show(); });
  const touch = () => { touched = true; $('#hint').textContent = ''; };
  temp.addEventListener('pointerdown', touch);
  show();

  // ───── ランプのひもで昼と夜 ─────
  const setNight = on => {
    night = on;
    top.classList.toggle('night', on);
    lampBtn.setAttribute('aria-pressed', on);
    lampBtn.querySelector('span').textContent = on ? '昼にする' : '夜にする';
    label(); pose();
    spring('#cord', { y: [14, 0] }, { stiffness: 500, damping: 11 });
    spring('#lamp', { rotate: [2.4, 0] }, { stiffness: 60, damping: 4 });
  };
  lampBtn.onclick = $('#cord').onclick = () => setNight(!night);

  // ───── アプリの画面 ─────
  $$('.tabs button').forEach(b => b.onclick = () => {
    $$('.tabs button').forEach(x => x.setAttribute('aria-pressed', x === b));
    $$('#phone img').forEach(i => i.classList.toggle('on', i.dataset.shot === b.dataset.shot));
    const mood = b.dataset.shot === 'cold' ? 'cold' : 'idle';
    [['.pop.o', 'oboro'], ['.pop.k1', 'kasure']].forEach(([s, n]) => { $(s).src = `actors/${n}-${mood}.webp`; spring(s, { scale: [.94, 1] }); });
  });
  if (!calm && inView) {
    inView('.show', () => {
      spring('.pop.o', { x: [90, 0], rotate: [14, 0] }, { stiffness: 130, damping: 13 });
      spring('.pop.k1', { x: [-90, 0], rotate: [-10, 0] }, { stiffness: 130, damping: 13, delay: .13 });
    }, { amount: .35 });
  }

  // ───── 描く。夜の濃さは場面の色と同じ速さで動かす ─────
  if (!calm) {
    const frame = () => {
      dark += ((night ? 1 : 0) - dark) * .12;
      if (Math.abs(dark - (night ? 1 : 0)) < .004) dark = night ? 1 : 0;
      actors.forEach(a => a.draw());
      requestAnimationFrame(frame);
    };
    requestAnimationFrame(frame);

    addEventListener('load', () => {
      // つまみを動かした瞬間に変わるように、先に取っておく
      setTimeout(() => { for (const c of ['cold', 'hot', 'cheer', 'tap']) hero.forEach(a => file(`actors/${a.name}-${c === 'cheer' ? a.joy : c}.mp4`).catch(() => {})); file('actors/torobi-sleep.mp4').catch(() => {}); }, 900);
      // 誰も触らなければ、一度だけ自分で動いて見せる
      setTimeout(() => {
        if (touched || night || scrollY > 200) return;
        const go = (from, to) => animate(from, to, { duration: 1.3, ease: [.63, .37, .3, .94], onUpdate: v => { if (!touched) { temp.value = v; show(); } } });
        go(23.7, 17.4).then(() => setTimeout(() => !touched && go(17.4, 23.7), 3600));
      }, 4200);
    });
  }
}
