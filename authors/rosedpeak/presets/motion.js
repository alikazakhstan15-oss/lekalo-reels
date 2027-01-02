// Пресеты движения, снятые покадрово с референсов rosedpeak. Время — секунды.
const P = {
  // 8396 @0.60, @11.87, @13.97: частота 2.55–2.62 Гц, затухание 3.9–4.9, перелёт 23–24%
  popSmall: { rise: .13, freq: 2.6, decay: 4.2, amp: .038 },
  // 8397 @12.31: крупная группа тяжелее — частота 1.8 Гц, перелёт 17%
  popBig:   { rise: .17, freq: 1.8, decay: 3.5, amp: .035 },
  // 8394 @4.17, @5.17, @23.27: наезд 1.00 <-> 1.20, 13 кадров из 30
  punch:    { scale: 1.2, dur: .42, ease: [.88, .05, .17, .87] },
  // 8396 @0.33: мягкий наезд под хук, 1.00 -> 1.18
  pushSoft: { scale: 1.18, dur: 1.16, ease: [.36, .12, 0, .86] },
  // 8394/8396: слово проявляется прозрачностью и мягко подъезжает
  wordFade: { dur: .36, dy: .25 },
  // 8397 @6.9: буквы растут по очереди, ~1.3 кадра на букву
  letters:  { step: .045, dur: .2 },
  // 8395 @0.13–0.57: капли -> буквы за ~13 кадров (размытие альфы + порог)
  goo:      { dur: .48, blur: 46, cut: .45, gain: 26 },
  // 8395 @5.20: 4 кадра до + 4 кадра после; 8397: 2 + 2..3
  invert:   { pre: 4, post: 4 },
};
const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
function bezier([x1, y1, x2, y2]) {
  const f = (a, b, s) => 3*a*s*(1-s)**2 + 3*b*s*s*(1-s) + s**3;
  return x => { x = clamp(x); let a = 0, b = 1; for (let i = 0; i < 30; i++) { const m = (a+b)/2; f(x1, x2, m) < x ? a = m : b = m; } return f(y1, y2, (a+b)/2); };
}
// Линейный вылет 0->1, дальше инерция: скорость * amp * sin / exp
function spring(t, p = P.popSmall) {
  if (t <= 0) return 0;
  if (t < p.rise) return t / p.rise;
  const q = t - p.rise;
  return 1 + (p.amp / p.rise) * Math.sin(2*Math.PI*p.freq*q) * Math.exp(-p.decay*q);
}
const tween = (t, t0, o, from, to) => from + (to - from) * bezier(o.ease)((t - t0) / o.dur);
const outCubic = x => 1 - (1 - clamp(x))**3;
if (typeof module !== 'undefined') module.exports = { P, spring, bezier, tween };
