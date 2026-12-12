# Grok パック5 — カフェの舞台を、背景と役者に分けて作る

ホーム（なかま）は1枚の絵ではなく、**背景の板の上に3匹の動画を重ねて**作る。背景に描き込むと、その子だけを動かせなくなるため。

## 重ね方（アプリ側は実装済み）

| 層 | 中身 | 置き場（名前が合えば、入れるだけで差し替わる） |
|---|---|---|
| 1 背景の板 | 9:16・キャラなし。昼と夜 | `Assets.xcassets/stage-day`・`stage-night` |
| 2 背景の動き | 板の動画のループ。いまは夜だけ（C-night-t048、2026-12-12 本人の指定） | `Resources/Video/stage-night.mp4`。止め絵 `stage-night` はその最初のコマ |
| 3 役者 | 緑で撮った動画を抜いた、透明つき HEVC | `Resources/Video/actor-<種>-<動き>.mov` |
| 4 アプリの札 | 温度・吹き出し・名札・記録ボタン | コード |

種は `bearded`（とろび）・`leopard`（かすれ）・`crested`（おぼろ）。動きは `idle tap feed relief cheer sleep cold hot`。
idle・sleep・cold・hot は流しっぱなしのループ、ほかは1回流してループへ戻る。どの動画も**ホームポーズで始まりホームポーズで終わる**ので、つなぎ目なしで渡せる。
動画が1本も無い子は、決めポーズの止め絵（`hero-<種>`）か、図形の絵で代わりにする。

## 居場所（板の上の 0〜1。`app/Sources/Views/CafeStage.swift` の `Stage.spot`）

| 子 | 場所 | x | 足の高さ | 体の高さ |
|---|---|---|---|---|
| とろび | 左・ヒートランプの下の平たい岩（天板 0.525〜0.535） | 0.235 | 0.535 | 0.13 |
| かすれ | 中ほど・カウンターの上、切り株の手前 | 0.60 | 0.585 | 0.10 |
| おぼろ | 右上・丸太の棚（奥の縁 0.326・手前の縁 0.36） | 0.76 | 0.343 | 0.11 |

2026-12-12 に昼の板（B-day-t038）の上で実測した。402×874 の画面では、板の x 0.09〜0.91 だけが見える。
夜の動く板（C-night-t048、416×752）は、幅で合わせると昼の板とほぼ同じ配置に重なる（絵の縁で照合して約1%）。
居場所は昼夜で共通のまま。
体の高さは「ホームポーズの体の枠」の高さ。動画は正方形で体より大きいので、`Act.box`（ActorBoxes.swift、
取り込みが idle の最初のコマから測って書く）で体の枠を居場所に合わせ、残りははみ出したまま重ねる。
同じ置き方を、記録帳・お祝い・のぞく・おるすばん でも使う（`ActorFigure`）。

## 再生の約束

- 1回だけの動き（tap・feed・relief・cheer）の後ろに、ループを並べておく（AVPlayerLooper の
  `loopingItemsFollowExistingItems`）。終わりからループへ切れ目なく渡る
- 最初の動画が出るまでは、いまのループの最初のコマ（`actor-<種>-<idle|sleep|cold|hot>.png`）を下敷きに出す。
  動きを減らす設定のときも、この止め絵
- 差し替えは、新しい層の最初のコマが出てから。**さわった反応は、その場で切り替える**（待機ループは途中で姿が
  動いているので、溶かすと2匹が重なって見えた）。段差は同時に始まる「ブルっ」（ActorFigure の shiver と
  Haptics.brr）が隠す。**気分が変わるとき**（寝る・寒い・暑い）だけ 0.35 秒で溶かす
- 寝ている・寒い・暑いときにさわっても、起きた姿の動画には飛ばない（震えるだけ）。記録の反応は流し、
  終わったら起きた待機から元の様子へ溶かして戻る。同じ反応の連打は、頭から流し直さない
- 1回だけの動きは、最初に動き出すコマの1コマ前から切る（Grok の動画は頭に1秒ほど止まった所がある）
- 寝た止め絵は、体の下端を起きているときの足もとへ下ろす（止め絵の中で高い所に描かれていて、宙に浮いて見えた）。
  寝た止め絵は全体に緑がかかっていて体まで半分透けたので、透明度を体の中だけ不透明に戻す
- 白い息が出る動画（とろびの寒い t088）は、chromakey ではなく緑の量で色を分けて抜き、枠の近くで薄くする
  （chromakey だと息が灰色の破片になり、枠で直線に切れた）
- 書き出しの前に、色に透明度を掛けておく（premultiply）。AVPlayerLayer は色を掛けた後として足すので、
  掛けないと抜いた所に残った色が薄い四角になって見えた（2026-12-12、実機前のシミュレータで確認）

## 取り込み（app/ で）

採用表 `art/grok/pack5/selection.json` を直して、まとめて入れ直す（板・決めポーズ・役者・体の枠まで）。

```sh
uv run --with pillow --with numpy python -I tools/import-pack5.py            # 全部
uv run --with pillow --with numpy python -I tools/import-pack5.py --only bearded   # 1匹だけ
```

入れたら、通しの UI テストで、おるすばん→ただいま・3匹をさわる・3つのタブを確かめる（写真は SHOTS に出る）。

```sh
TEST_RUNNER_SHOTS=<写真の置き場> xcodebuild test -project ReptilesCafe.xcodeproj -scheme ReptilesCafe \
  -destination 'id=<シミュレータ>' -derivedDataPath build-sim
```

緑（#00FF00）はこちらで抜く。キャラと小物に緑を使わない（ごはんは黄色いカボチャ・茶色の虫・オレンジの果物）。

## 頼み方

### A　決めポーズを磨く（いまの3枚）

もう良い。足りない所だけ直す。その絵を作ったチャットで続けて、1枚ずつ

- 添える絵：torobi-pounce、kasure-wink、oboro-leap
- 比率：1:1　／　その絵のチャットで続けて
- とろび　◎ くさびの形と、手前に伸びる手の遠近が効いている。直す4つ：ほっぺの赤み／フトアゴの「ひげ」（あご下のトゲの房）が無い／後ろ足が蹴っていない／影が無く平たい
- かすれ　◎ 舌と片目つぶり、尾の動きの線が効いている。直す4つ：ほっぺ／後ろ足が宙に浮いて落ちているように見える／尾が長すぎて芋虫に見える／影
- おぼろ　◎ ✕の形が一目で読める。直す5つ：ほっぺ／まつげから首へ続くトゲの列が無い／指先が丸いだけ／真っ白で平たい／腕が人の腕に見える

**とろび**

```
Edit this image. Keep the pose, the framing, the colors and everything else exactly the same, and change only this:
1) remove the pink blush on the cheeks completely;
2) add the bearded dragon's beard: a row of short soft spikes under the jaw, puffed out, one shade darker red;
3) make the hind legs push off behind with the toes stretched back, so the pounce has power;
4) add one hard-edged darker shadow tone on the underside of the body, the legs and the tail (flat cel shading) so it has volume;
Thick dark chocolate outline, flat cel shading with one hard-edged shadow tone, no gradients, no blur.
```

**かすれ**

```
Edit this image. Keep the pose, the framing, the colors and everything else exactly the same, and change only this:
1) remove the pink blush on the cheeks completely;
2) plant both hind feet firmly on an invisible floor so it is clearly standing up on its hind legs, not falling;
3) make the tail shorter and plumper like a real leopard gecko's fat tail, keep the curl and the motion marks;
4) add one hard-edged darker shadow tone on the underside of the body, the legs and the tail (flat cel shading) so it has volume;
Thick dark chocolate outline, flat cel shading with one hard-edged shadow tone, no gradients, no blur.
```

**おぼろ**

```
Edit this image. Keep the pose, the framing, the colors and everything else exactly the same, and change only this:
1) remove the pink blush on the cheeks completely;
2) add the crested gecko's crests: a soft fringe of small spikes running from above each eye along the sides of the head down the neck;
3) make the toe pads wide and flat with fine lines across them, like a real crested gecko;
4) add a cream-beige hard shadow tone so the white body is not flat;
5) bend the front legs at a lizard-like elbow angle instead of human-like arms;
Thick dark chocolate outline, flat cel shading with one hard-edged shadow tone, no gradients, no blur.
```

### B　店の舞台（背景だけ）昼・夜

キャラは描かない。足場（岩・木の家・枝）だけ描いて、上を空ける。立ち位置はこちらで絵を見て合わせる

- 添える絵：torobi-pounce
- 比率：9:16　／　新しいチャット
- キャラは別に動かして重ねる。背景に描くと、その子だけ動かせなくなる。
- 上15%と下30%はアプリの文字とボタンが乗る。そこは静かに。

**昼**

```
Background plate for a mobile game home screen, vertical 9:16, straight front view, NO characters. The inside of a tiny cozy reptile café during the day, in exactly the drawing style of the attached image.
Layout from top to bottom:
- top 15%: a dark wooden ceiling beam with two pendant lamps hanging down (calm – the app's top bar covers it).
- 15–45%: a back wall of warm wooden planks. On the RIGHT, a sturdy horizontal wooden branch mounted on the wall at about 38% height, flat and wide on top, with a few small hanging leaves only at its two ends. Keep the space ABOVE the branch completely empty.
- in the upper middle: a small round window with a sunny sky; on the LEFT a short shelf with two potted succulents.
- at about 62% height: the top surface of a long thick wooden counter. On it, on the LEFT at about 30% width, a flat smooth basking rock under a small clamp heat lamp; on the RIGHT at about 72% width, a cork half-log hide. Keep the space ABOVE the rock and ABOVE the hide completely empty – characters will stand there.
- bottom 30%: the front of the counter with simple wooden panels (calm – the app's buttons cover it).
Keep the middle of the wall simple. No characters, no animals, no people, no text.

STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

**夜（同じチャットで続けて）**

```
The same café plate at night, same layout, same rock, hide and branch in the same places: the pendant lamps glow warm amber with hard-edged flat light cones (no blur), the heat lamp glows orange, the wall is a darker plum-brown, the round window shows a crescent moon and a few stars. No characters.
```

### C　店の舞台の動画（背景だけ）

B の絵を「動画にする」。ずっと流しておくので、ほとんど動かさない

- 添える絵：B の昼、B の夜
- 比率：6秒　／　B の絵から「動画にする」

**昼**

```
Very subtle ambient loop: the pendant lamps sway a tiny bit, the small leaves at the branch ends sway, clouds drift slowly across the window, a few dust motes float in the light. Camera locked. Nothing else moves. No characters appear. Seamless loop. Keep the flat cel shading.
```

**夜**

```
Very subtle ambient loop: the lamp light flickers softly, the heat lamp glows, stars twinkle in the window, the small leaves sway. Camera locked. Nothing else moves. No characters appear. Seamless loop. Keep the flat cel shading.
```

### D1　とろびの止め絵（緑の背景）

動画の出発点。ホームポーズ＋寝る・寒い・暑いの4枚。A で磨いた絵を添える

- 添える絵：torobi-pounce
- 比率：1:1　／　A のとろびのチャットで続けて
- 緑の背景はこちらで抜く。キャラと小物に緑を使わない（ごはんは黄色いカボチャ・茶色の虫・オレンジの果物）。

**ホームポーズ**

```
Draw the bearded dragon from the attached image in a calm HOME POSE that every animation will start and end with: standing proudly on all four legs, chest up, head raised high and turned three-quarter toward the viewer, beard slightly puffed, tail lying in a relaxed S-curve behind, a confident little grin. Full body, nothing cropped, centered, the character fills about 70% of the image height, its feet on an invisible floor line at 90% of the image height. Same drawing style, colors and markings as the attached image, NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.

STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

**寝る**

```
Same bearded dragon, same drawing style, same size and position, feet on the same invisible floor line, now asleep lying flat on its belly with its front legs tucked back along its sides, eyes closed. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

**寒い**

```
Same bearded dragon, same drawing style, same size and position, feet on the same invisible floor line, now hunched and shivering, hugging itself, wrapped in a small terracotta knitted scarf, eyes squeezed. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

**暑い**

```
Same bearded dragon, same drawing style, same size and position, feet on the same invisible floor line, now lying flat on its belly with its mouth wide open to cool down (gaping, a real bearded dragon habit), one sweat drop. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

### D2　かすれの止め絵（緑の背景）

動画の出発点。ホームポーズ＋寝る・寒い・暑いの4枚。A で磨いた絵を添える

- 添える絵：kasure-wink
- 比率：1:1　／　A のかすれのチャットで続けて
- 緑の背景はこちらで抜く。キャラと小物に緑を使わない（ごはんは黄色いカボチャ・茶色の虫・オレンジの果物）。

**ホームポーズ**

```
Draw the leopard gecko from the attached image in a calm HOME POSE that every animation will start and end with: standing low and relaxed on all four legs, body in a gentle S-curve, head turned toward the viewer with big calm eyes, plump tail curled to one side with the tip lifted. Full body, nothing cropped, centered, the character fills about 70% of the image height, its feet on an invisible floor line at 90% of the image height. Same drawing style, colors and markings as the attached image, NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.

STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

**寝る**

```
Same leopard gecko, same drawing style, same size and position, feet on the same invisible floor line, now asleep curled into a donut with its plump tail wrapped around its body, eyes closed. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

**寒い**

```
Same leopard gecko, same drawing style, same size and position, feet on the same invisible floor line, now curled tight and shivering, wrapped in a small plum knitted scarf. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

**暑い**

```
Same leopard gecko, same drawing style, same size and position, feet on the same invisible floor line, now stretched out flat and long with its legs splayed, eyes half closed, one sweat drop. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

### D3　おぼろの止め絵（緑の背景）

動画の出発点。ホームポーズ＋寝る・寒い・暑いの4枚。A で磨いた絵を添える

- 添える絵：oboro-leap
- 比率：1:1　／　A のおぼろのチャットで続けて
- 緑の背景はこちらで抜く。キャラと小物に緑を使わない（ごはんは黄色いカボチャ・茶色の虫・オレンジの果物）。

**ホームポーズ**

```
Draw the crested gecko from the attached image in a calm HOME POSE that every animation will start and end with: crouched on all four legs ready to jump, toes spread wide, head up looking at the viewer, tail curled into a loose hook behind, eyelash crests perked up. Full body, nothing cropped, centered, the character fills about 70% of the image height, its feet on an invisible floor line at 90% of the image height. Same drawing style, colors and markings as the attached image, NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.

STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

**寝る**

```
Same crested gecko, same drawing style, same size and position, feet on the same invisible floor line, now asleep curled on its side with its tail coiled, eyes closed. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

**寒い**

```
Same crested gecko, same drawing style, same size and position, feet on the same invisible floor line, now hunched and shivering, wrapped in a small mustard-yellow knitted scarf. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

**暑い**

```
Same crested gecko, same drawing style, same size and position, feet on the same invisible floor line, now drooping and flattened, mouth slightly open, one sweat drop. NO pink blush.
Background: one perfectly flat pure chroma-key green (#00FF00), edge to edge – no floor, no shadow, no gradient, no other objects. Do not use any green anywhere on the character or on any prop.
```

### E1　とろびの動画（8本）

上の5本はホームポーズの絵から、下の3本は寝る・寒い・暑いの絵から「動画にする」

- 添える絵：torobi-pounce
- 比率：6秒　／　D の絵から「動画にする」
- どれも「ホームポーズで始まり、ホームポーズで終わる」。だから、つなぎ目なしで次の動きへ渡せる。
- 緑が揺れた・影が出た・キャラが枠から出た、は引き直し。

**待機（ループ）**　→ `actor-bearded-idle`

```
Breathes slowly, blinks once, does one quick double head-bob (a real bearded dragon habit), then looks around proudly. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**さわられた**　→ `actor-bearded-tap`

```
Startled by a tap on the screen: a little hop in place with wide eyes, then turns its head to look straight at the viewer and grins. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**ごはん**　→ `actor-bearded-feed`

```
A small yellow squash cube drops in from the top. It pounces forward, chomps it with its mouth wide open, chews happily with puffed cheeks, then goes back to its pose. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**うんち（すっきり）**　→ `actor-bearded-relief`

```
It relaxes: stretches its whole body long with its eyes closed in relief, a few small yellow star sparkles pop around it, then it settles back. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**お祝い**　→ `actor-bearded-cheer`

```
Two quick head bobs, waves one front arm in a slow circle (a real bearded dragon greeting), then jumps up toward the camera with its mouth open, lands and bounces. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**寝る（ループ）**　→ `actor-bearded-sleep`

```
Sleeps peacefully: slow breathing, the tail tip moves once, a tiny shift of the head. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**寒い（ループ）**　→ `actor-bearded-cold`

```
Shivers in small quick bursts, pulls the scarf tighter, little breath puffs. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**暑い（ループ）**　→ `actor-bearded-hot`

```
Slow heavy breathing, the sweat drop slides down, the mouth opens and closes slowly. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

### E2　かすれの動画（8本）

上の5本はホームポーズの絵から、下の3本は寝る・寒い・暑いの絵から「動画にする」

- 添える絵：kasure-wink
- 比率：6秒　／　D の絵から「動画にする」
- どれも「ホームポーズで始まり、ホームポーズで終わる」。だから、つなぎ目なしで次の動きへ渡せる。
- 緑が揺れた・影が出た・キャラが枠から出た、は引き直し。

**待機（ループ）**　→ `actor-leopard-idle`

```
Breathes slowly, blinks, flicks out its little tongue once to lick its own eye, and the tail tip twitches side to side twice. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**さわられた**　→ `actor-leopard-tap`

```
Startled by a tap: freezes for a moment, its plump tail wiggles fast, then it turns its head to the viewer with a calm smile. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**ごはん**　→ `actor-leopard-feed`

```
A small brown mealworm wriggles in on the invisible floor. It lowers its body, wiggles its tail like a hunting cat, pounces and snaps it up, then licks its lips. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**うんち（すっきり）**　→ `actor-leopard-relief`

```
A relieved sigh with its eyes closed, its body stretches long and low, a few small yellow star sparkles pop, then it settles back. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**お祝い**　→ `actor-leopard-cheer`

```
Crouches low, wiggles its fat tail fast, hops up in a little spin, lands, then licks its own big eye and winks at the viewer. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**寝る（ループ）**　→ `actor-leopard-sleep`

```
Sleeps peacefully: slow breathing, the tail tip moves once, a tiny shift of the head. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**寒い（ループ）**　→ `actor-leopard-cold`

```
Shivers in small quick bursts, pulls the scarf tighter, little breath puffs. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**暑い（ループ）**　→ `actor-leopard-hot`

```
Slow heavy breathing, the sweat drop slides down, the mouth opens and closes slowly. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

### E3　おぼろの動画（8本）

上の5本はホームポーズの絵から、下の3本は寝る・寒い・暑いの絵から「動画にする」

- 添える絵：oboro-leap
- 比率：6秒　／　D の絵から「動画にする」
- どれも「ホームポーズで始まり、ホームポーズで終わる」。だから、つなぎ目なしで次の動きへ渡せる。
- 緑が揺れた・影が出た・キャラが枠から出た、は引き直し。

**待機（ループ）**　→ `actor-crested-idle`

```
Breathes, blinks slowly, looks left and right, curls and uncurls its tail tip, its toes flex. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**さわられた**　→ `actor-crested-tap`

```
Startled: a small hop straight up with all four legs spread, lands softly, then tilts its head at the viewer. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**ごはん**　→ `actor-crested-feed`

```
A tiny dish of orange fruit puree slides in. It leans down and licks the puree with a long pink tongue, then licks its own eye happily. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**うんち（すっきり）**　→ `actor-crested-relief`

```
Stretches up tall with a relieved smile, a few small yellow star sparkles pop around it, then it settles back. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**お祝い**　→ `actor-crested-cheer`

```
Leaps straight at the camera and sticks to the screen glass with its splayed toe pads, belly pressed against the glass, then peels off and drops back to its pose. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**寝る（ループ）**　→ `actor-crested-sleep`

```
Sleeps peacefully: slow breathing, the tail tip moves once, a tiny shift of the head. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**寒い（ループ）**　→ `actor-crested-cold`

```
Shivers in small quick bursts, pulls the scarf tighter, little breath puffs. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```

**暑い（ループ）**　→ `actor-crested-hot`

```
Slow heavy breathing, the sweat drop slides down, the mouth opens and closes slowly. Small, gentle, continuous motion that can loop seamlessly. Camera locked: no zoom, no pan, no shake. The flat green background never changes – no shadows, no particles, no floor, no light effects on it. The character never leaves the frame, its feet come back to the same spot, and it ends in exactly the same pose as the first frame. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no confetti, no text.
```
