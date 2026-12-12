# Grok パック6 — みまもり（寄って見る観察動画）

スマホを置いたまま20秒さわらないと、アプリが3匹のうち1匹へゆっくり寄り、一瞬暗転して、その子の観察動画に変わる。
タップすると引いて、いつもの なかま に戻る（アプリ側は実装済み・2026-12-12）。このパックは、その観察動画6本の頼み方。

**使い方。** W1〜W6 を1本ずつ、手順を上から順にやる。
プロンプトは、どれも全文が1つの枠に入っている。枠ごとコピーして貼るだけで足りる（後ろに何かを付け足すことはない）。
添える絵は、そのプロンプトのすぐ上にある直リンクから開いて保存する。

**ねらい。** 飼っている人がケージの前で「いつまでも見ていられる」と言う時間を、離れていても持てるようにする。
主役は **ほとんど止まっていて、生きている** こと。呼吸と、その種らしい小さな仕草だけで足りる。
大きく動かすと、見守りではなくアニメのキャラになる。

## アプリでの流れ（実装済み）

1. なかま を開いたまま20秒さわらない → 1匹へ 2.3 倍まで寄る（2.2秒）。まわりは奥行きに合わせてぼける
2. 寄りきったら 0.35 秒で暗転 → 観察動画（0.8 秒で明ける）
3. 40 秒たったら、暗転して次の子へ。タップで引いて なかま に戻る
4. どの動画を出すかは、アプリの「いまの様子」で決める。とろびは昼に起きて夜に寝る。かすれ・おぼろは夜に起きて昼に寝る
5. 寒い・暑いときは動画にしない。舞台に寄ったまま、いまの様子を見せる（ごまかさない）
6. 動画がまだ無い子も、舞台に寄ったまま見せる。入れたものから順に出る

## 6本

| | 置き場（`app/Resources/Video/`） | 光 | 場所 | 見どころ |
|---|---|---|---|---|
| W1 | `watch-bearded-awake.mp4` | 昼 | ヒートランプの下の平たい岩 | 体を平たく広げて温まる。ゆっくりした腕振り |
| W2 | `watch-bearded-sleep.mp4` | 夜（ランプ消灯） | 同じ岩 | 岩の縁にあごを乗せて寝る（「フトアゴの枕」）。全身の脱力 |
| W3 | `watch-leopard-awake.mp4` | 夜 | カウンターの上、切り株の家の前 | レオパスマイル。まばたき、口のまわりをぺろり、太いしっぽがゆらり |
| W4 | `watch-leopard-sleep.mp4` | 昼 | 切り株の家の入口 | 丸くなって目を閉じて寝る。深く寝ると後ろ足が伸びる |
| W5 | `watch-crested-awake.mp4` | 夜 | 壁の丸太の枝 | 舌で目をなめる（まぶたが無い）。まつ毛の飾り。しっぽを枝に巻く |
| W6 | `watch-crested-sleep.mp4` | 昼 | 同じ枝 | 目を開けたまま、瞳を細い線にして休む |

**背景と子は分けない。** 1本の動画に一緒に描く。寄った絵では、光・影・足の接地が子と一緒に動かないと作り物に見えるため。
舞台との小さなずれは、間の暗転が隠す。

## 壁紙となじませる約束（6本共通。プロンプトにはもう書き込んである）

1. **同じ店の、同じ場所へ寄った絵にする。** 添える絵は「舞台の板（その時間帯）」と「その子の絵」。
   とろび・かすれの寝る動画は、アプリの寝姿の絵を3枚目に添えて、寝姿を揃える
2. **構図はアプリの寄り方に合わせる。** その子の体の中心を **横 50%・縦 46%**、乗っている面（岩・天板・枝）を縦 55〜60% あたりに水平に置く。暗転が明けたとき「さっきの場所のまま近づいた」に見える
3. **下 25% は静かに。** 名前の札とグラデーションが乗る。上 8% は時計と電池。左右 5% は傾け（ジャイロ）で見切れるので、大事なものを置かない
4. **背景は子より暗く、色を浅く、描き込みを減らす。** 子がいちばん明るく細かい。ぼかし（ボケ）にはしない（パック5の絵柄が崩れる）
5. **光は時間帯で決める。** 起きている子は活動する時間帯の光、寝ている子は休む時間帯の光（上の表）
6. **カメラは固定。** 最初と最後は同じ姿勢。取り込みで、つなぎ目を1秒溶かす
7. **音は使わない。** 取り込みで捨てる

## 動きの約束（爬虫類好きの目）

飼っている人が見たいのは、本物の時間割（夜行性の子は昼に寝る）と、寝ているか起きているかが一目で分かること。
**病気のサインを「かわいい」として描かない。** 動きは最小でよく、呼吸だけで足りる場面が多い。
周期や秒数（呼吸の速さなど）は **未確認**。絵として読める遅さにする。

**とろび（フトアゴヒゲトカゲ）**
- 見せる：体を平たく広げて温まる。腕をゆっくり回す「腕振り」。明かりが消えると寝る。寝姿はあごを乗せる・寄りかかる・脱力
- 見せない：ひげが黒い（ストレス）。速い首振り（威嚇）。涼しい所で口を開けたまま（不調）。昼に温まりながら口を半開きにするのは普通だが、見る人に病気と区別がつかないので描かない
- 夜の寝る動画はヒートランプを消す。舞台の夜の板はランプが灯っているが、本物は消灯して寝る。ずれは暗転が隠す

**かすれ（ヒョウモントカゲモドキ）**
- 見せる：口の線の「レオパスマイル」。片目のつぶり・まばたき・あくび（くつろいでいる）。口のまわりをなめる。のどの呼吸。しっぽはゆっくり揺らすだけ。昼は家の中で目を閉じて寝る。深く寝ると脚が伸びる
- 見せない：しっぽの速い震え（獲物に飛びかかる前）。ガラスや壁をよじ登る。真上を見上げる姿勢（今回の出典外・未確認。神経の病気の症状として知られる）

**おぼろ（クレステッドゲッコー）**
- 見せる：舌で自分の目をなめる（まぶたが無い）。舌をちょろっと出す。目の上のまつ毛の飾り。枝に巻くしっぽ。昼は枝の高い所で、目を開けたまま瞳を細くして休む
- 見せない：まばたき・目を閉じる。頭を下にしてぶら下がり、しっぽが体に垂れかかる寝方（しっぽが曲がる病気につながる）。再生したしっぽ（この種は生え直さない）
- アプリの寝姿の絵（`actor-crested-sleep.png`）は目を閉じて描いてある。W6 に添えると目を閉じた絵が出るので、W6 には添えない

## 1本ずつの作り方

どの1本も、**止め絵を1枚作る → その止め絵から動画を2〜3本作る** の順。
動画は「呼吸だけ」が1本と「仕草」が1〜2本。取り込みで「呼吸 → 仕草1 → 呼吸 → 仕草2」とつないで1本にする
（同じ仕草が数秒おきに繰り返されないように）。

---

### W1　とろび・起きている（昼）→ `watch-bearded-awake`

作るもの：止め絵1枚 → 動画3本（呼吸だけ／腕振り／ランプを見上げる）

1. Grok で **新しいチャット** を開く。このチャットは W1 だけに使う（共有リンクに、ほかの動画が混ざらないように）
2. 下の「止め絵」にある2枚を、リンクから開いて保存する（iPhone は画像を長押し →「"写真"に保存」。Mac は右クリック →「名前を付けて画像を保存」）
3. Grok の添付（＋）から、**1枚目 → 2枚目の順** に添える
4. 「止め絵」のプロンプトを枠ごとコピーして貼り、送る。比率を選べるなら **9:16（縦）**
5. 出た絵から1枚選ぶ（基準は下の「引き直しの目安」）。合うものが無ければ、同じプロンプトでもう一度送る
6. 選んだ絵で「動画にする」を押し、「動画1」のプロンプトを貼って作る。長さを選べるなら長いほう
7. 5 で選んだ同じ止め絵に戻り、「動画2」「動画3」も同じように作る
8. このチャットの共有リンクを Claude に渡す（取り込みはこちらでやる。自分で入れるなら下の「取り込み」）

#### 止め絵

添える絵（この順で）
1. 昼の板 → [stage-day.jpg](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/stage-day.imageset/stage-day.jpg)
2. とろび → [hero-bearded.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/hero-bearded.imageset/hero-bearded.png)

```text
Close-up observation shot, vertical 9:16. The camera has walked right up to the flat basking rock under the clamp heat lamp in the café of the first attached image (daytime), and the bearded dragon from the second attached image is basking on it. Same café, same daylight, same drawing style and colors.
The dragon lies on the smooth grey rock with its body pressed wide and flat to soak up the warmth, front legs relaxed, head raised a little, eyes half-closed with pleasure, mouth closed, beard pale cream and relaxed (not dark, not puffed out). Red-orange body with blue-grey spots, exactly like the second attached image. The black clamp heat lamp at the upper left throws a warm, hard-edged cone of light onto its back; behind it, the warm wooden plank wall.
FRAMING: the animal's body centre at 50% width and 46% height, the animal about 60–65% of the image width, the surface it rests on running level across the frame just below it. The background is drawn simpler, a little darker and less saturated than the animal, so the animal is the brightest and most detailed thing. Bottom 25%: only calm surface (text will sit there). Top 8% and the left and right 5%: nothing important. No other animals, no people, no text.
STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

#### 動画1：呼吸だけ

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still, like a living photograph. Only tiny, slow, natural movements: the body breathes slowly, the sides rise and fall gently, the throat pulses softly, the eyes stay half-closed in the warmth. The light cone shimmers very slightly and a few dust motes drift slowly through it. No head bobbing, no dark beard, no open mouth.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画2：腕振り

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. Halfway through, the dragon slowly lifts one front leg and waves it in a small, slow circle, then puts it back down exactly where it was. Slow breathing throughout, eyes half-closed. No head bobbing, no dark beard, no open mouth.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画3：ランプを見上げる

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. Once, the dragon slowly opens its eyes, turns one eye up toward the warm lamp, then slowly half-closes its eyes again with pleasure. Slow breathing throughout. No head bobbing, no dark beard, no open mouth.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

---

### W2　とろび・寝ている（夜）→ `watch-bearded-sleep`

作るもの：止め絵1枚 → 動画2本（寝息だけ／指がぴくり）

1. Grok で **新しいチャット** を開く。このチャットは W2 だけに使う
2. 下の「止め絵」にある **3枚** を、リンクから開いて保存する（iPhone は画像を長押し →「"写真"に保存」。Mac は右クリック →「名前を付けて画像を保存」）
3. Grok の添付（＋）から、**1枚目 → 2枚目 → 3枚目の順** に添える。3枚目はアプリの寝姿の絵で、寝姿を揃えるために添える
4. 「止め絵」のプロンプトを枠ごとコピーして貼り、送る。比率を選べるなら **9:16（縦）**
5. 出た絵から1枚選ぶ。**ヒートランプが点いている絵は選ばない**（本物は消灯して寝る）。ほかの基準は下の「引き直しの目安」
6. 選んだ絵で「動画にする」を押し、「動画1」のプロンプトを貼って作る。長さを選べるなら長いほう
7. 5 で選んだ同じ止め絵に戻り、「動画2」も同じように作る
8. このチャットの共有リンクを Claude に渡す

#### 止め絵

添える絵（この順で）
1. 夜の板 → [stage-night.jpg](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/stage-night.imageset/stage-night.jpg)
2. とろび → [hero-bearded.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/hero-bearded.imageset/hero-bearded.png)
3. とろびの寝姿 → [actor-bearded-sleep.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Video/actor-bearded-sleep.png)

```text
Close-up observation shot, vertical 9:16, of the flat basking rock under the clamp heat lamp in the café of the first attached image, at night. The bearded dragon from the second attached image is fast asleep on it, in the same relaxed sleeping pose as the third attached image: chin resting on the edge of the rock like a pillow, eyes closed, body flat and completely relaxed, legs lying loosely along its sides. Red-orange body with blue-grey spots, exactly like the second attached image.
The heat lamp above is switched off (a dark bulb) – the dragon sleeps in the dark. Soft light only: a dim warm amber glow from the pendant lamps far above and cool blue moonlight from the round window. The wall is dark plum-brown.
FRAMING: the animal's body centre at 50% width and 46% height, the animal about 60–65% of the image width, the surface it rests on running level across the frame just below it. The background is drawn simpler, a little darker and less saturated than the animal, so the animal is the brightest and most detailed thing. Bottom 25%: only calm surface (text will sit there). Top 8% and the left and right 5%: nothing important. No other animals, no people, no text.
STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

#### 動画1：寝息だけ

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still, deeply asleep. Only slow breathing: the back rises and falls very slowly. The eyelids stay closed the whole time. The moonlight shimmers very faintly. No waking up, no head movement.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画2：寝ながら指がぴくり

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Deeply asleep. Once, a back toe twitches a tiny bit in its sleep, then everything is still again. Slow breathing throughout, eyes closed the whole time. No waking up.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

---

### W3　かすれ・起きている（夜）→ `watch-leopard-awake`

作るもの：止め絵1枚 → 動画3本（呼吸だけ／まばたきして、ぺろり／首をかしげて、しっぽがゆらり）

1. Grok で **新しいチャット** を開く。このチャットは W3 だけに使う
2. 下の「止め絵」にある2枚を、リンクから開いて保存する（iPhone は画像を長押し →「"写真"に保存」。Mac は右クリック →「名前を付けて画像を保存」）
3. Grok の添付（＋）から、**1枚目 → 2枚目の順** に添える
4. 「止め絵」のプロンプトを枠ごとコピーして貼り、送る。比率を選べるなら **9:16（縦）**
5. 出た絵から1枚選ぶ。**黒い点の模様が、添えたかすれの絵と同じ並び方か** をいちばんに見る。ほかの基準は下の「引き直しの目安」
6. 選んだ絵で「動画にする」を押し、「動画1」のプロンプトを貼って作る。長さを選べるなら長いほう
7. 5 で選んだ同じ止め絵に戻り、「動画2」「動画3」も同じように作る
8. このチャットの共有リンクを Claude に渡す

#### 止め絵

添える絵（この順で）
1. 夜の板 → [stage-night.jpg](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/stage-night.imageset/stage-night.jpg)
2. かすれ → [hero-leopard.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/hero-leopard.imageset/hero-leopard.png)

```text
Close-up observation shot, vertical 9:16, of the wooden counter in front of the cork half-log hide in the café of the first attached image (night). The leopard gecko from the second attached image stands on the counter in front of the hide's dark opening: head turned three-quarter toward the viewer, big dark eyes wide open, the natural gentle smile line of its mouth, plump healthy tail resting in a soft curve, toes spread on the wood. White body with black spots, exactly like the second attached image.
Night light: a warm amber pool of light from the pendant lamp above, the hide's opening dark behind it, the wall dark plum-brown.
FRAMING: the animal's body centre at 50% width and 46% height, the animal about 60–65% of the image width, the surface it rests on running level across the frame just below it. The background is drawn simpler, a little darker and less saturated than the animal, so the animal is the brightest and most detailed thing. Bottom 25%: only calm surface (text will sit there). Top 8% and the left and right 5%: nothing important. No other animals, no people, no text.
STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

#### 動画1：呼吸だけ

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. Slow breathing: the throat pulses softly and the sides rise and fall. The eyes stay open and look around just a little. The amber light shimmers faintly. No fast tail shaking, no open mouth, no looking straight up, no climbing.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画2：まばたきして、ぺろり

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. Once, the gecko blinks slowly with both eyes, then licks its lips and nose with a quick little pink tongue, and settles back into the starting pose with its gentle smile. Slow breathing throughout. No fast tail shaking, no looking straight up.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画3：首をかしげて、しっぽがゆらり

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. Once, the gecko tilts its head slightly toward the viewer, and the tip of its plump tail sways slowly from side to side one time, lazily, then everything settles back into the starting pose. No fast tail shaking, no looking straight up.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

---

### W4　かすれ・寝ている（昼）→ `watch-leopard-sleep`

作るもの：止め絵1枚 → 動画2本（寝息だけ／後ろ足がのびる）

1. Grok で **新しいチャット** を開く。このチャットは W4 だけに使う
2. 下の「止め絵」にある **3枚** を、リンクから開いて保存する（iPhone は画像を長押し →「"写真"に保存」。Mac は右クリック →「名前を付けて画像を保存」）
3. Grok の添付（＋）から、**1枚目 → 2枚目 → 3枚目の順** に添える。3枚目はアプリの寝姿の絵（丸くなって寝る形）で、寝姿を揃えるために添える
4. 「止め絵」のプロンプトを枠ごとコピーして貼り、送る。比率を選べるなら **9:16（縦）**
5. 出た絵から1枚選ぶ。**目を閉じて、家の入口から見える所で丸くなっている絵** を選ぶ。ほかの基準は下の「引き直しの目安」
6. 選んだ絵で「動画にする」を押し、「動画1」のプロンプトを貼って作る。長さを選べるなら長いほう
7. 5 で選んだ同じ止め絵に戻り、「動画2」も同じように作る
8. このチャットの共有リンクを Claude に渡す

#### 止め絵

添える絵（この順で）
1. 昼の板 → [stage-day.jpg](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/stage-day.imageset/stage-day.jpg)
2. かすれ → [hero-leopard.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/hero-leopard.imageset/hero-leopard.png)
3. かすれの寝姿 → [actor-leopard-sleep.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Video/actor-leopard-sleep.png)

```text
Close-up observation shot, vertical 9:16, of the cork half-log hide in the café of the first attached image (daytime). The leopard gecko from the second attached image is asleep just inside the hide's opening, where we can still see it: curled up into a round ball with its plump tail wrapped around its body, chin tucked in, eyes closed, the natural gentle smile line – the same sleeping pose as the third attached image. White body with black spots, exactly like the second attached image.
Daylight: soft warm light falls across the opening; inside the hide is a little darker. Behind: the wooden plank wall.
FRAMING: the animal's body centre at 50% width and 46% height, the animal about 60–65% of the image width, the surface it rests on running level across the frame just below it. The background is drawn simpler, a little darker and less saturated than the animal, so the animal is the brightest and most detailed thing. Bottom 25%: only calm surface (text will sit there). Top 8% and the left and right 5%: nothing important. No other animals, no people, no text.
STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

#### 動画1：寝息だけ

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still, deeply asleep. Only slow breathing: the sides rise and fall gently. The eyes stay closed the whole time. A few dust motes drift slowly in the sunlight. No waking up.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画2：後ろ足がのびる

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Deeply asleep. Once, one back leg slowly slides out of the curl and stretches a little behind it with the toes spread, then slowly tucks back in, and the tip of the tail curls a little and relaxes. The eyes stay closed the whole time. No waking up.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

---

### W5　おぼろ・起きている（夜）→ `watch-crested-awake`

作るもの：止め絵1枚 → 動画3本（呼吸だけ／目をなめる／舌ちょろ、足を握り直す）

1. Grok で **新しいチャット** を開く。このチャットは W5 だけに使う
2. 下の「止め絵」にある2枚を、リンクから開いて保存する（iPhone は画像を長押し →「"写真"に保存」。Mac は右クリック →「名前を付けて画像を保存」）
3. Grok の添付（＋）から、**1枚目 → 2枚目の順** に添える
4. 「止め絵」のプロンプトを枠ごとコピーして貼り、送る。比率を選べるなら **9:16（縦）**
5. 出た絵から1枚選ぶ。**目の上のまつ毛の飾りがあり、瞳が丸く開いている絵**（夜で起きている）を選ぶ。ほかの基準は下の「引き直しの目安」
6. 選んだ絵で「動画にする」を押し、「動画1」のプロンプトを貼って作る。長さを選べるなら長いほう
7. 5 で選んだ同じ止め絵に戻り、「動画2」「動画3」も同じように作る。**途中でまばたき・目を閉じた動画は使わない**（この種にはまぶたが無い）
8. このチャットの共有リンクを Claude に渡す

#### 止め絵

添える絵（この順で）
1. 夜の板 → [stage-night.jpg](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/stage-night.imageset/stage-night.jpg)
2. おぼろ → [hero-crested.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/hero-crested.imageset/hero-crested.png)

```text
Close-up observation shot, vertical 9:16, of the horizontal wooden branch on the wall in the café of the first attached image (night). The crested gecko from the second attached image clings to the top of the branch: sticky toe pads gripping, tail curled around the branch, head raised and turned toward the viewer, the fringed crests above its eyes like eyelashes, big lidless eyes with wide-open pupils (it is night and it is awake). Pale body with soft markings, exactly like the second attached image. A few small leaves at the end of the branch.
Night light: cool moonlight from the round window on the left and a warm amber glow from the pendant lamp; the wall dark plum-brown.
FRAMING: the animal's body centre at 50% width and 46% height, the animal about 60–65% of the image width, the surface it rests on running level across the frame just below it. The background is drawn simpler, a little darker and less saturated than the animal, so the animal is the brightest and most detailed thing. Bottom 25%: only calm surface (text will sit there). Top 8% and the left and right 5%: nothing important. No other animals, no people, no text.
STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

#### 動画1：呼吸だけ

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. Slow breathing. The eyes stay open and never blink. A small leaf at the end of the branch sways very slightly, and the moonlight shimmers faintly.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画2：目をなめる（いちばんの見どころ）

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. Once, the gecko licks its own eye with a quick pink tongue – crested geckos have no eyelids and clean their eyes with their tongue – then the tongue goes back in and it returns to the starting pose. The eyes never close and never blink.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画3：舌ちょろ、足を握り直す

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost still. The gecko flicks its tongue out once to taste the air, turns its head slowly a little to the side and back, and one front foot re-grips the branch. The eyes never close and never blink.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

---

### W6　おぼろ・寝ている（昼）→ `watch-crested-sleep`

作るもの：止め絵1枚 → 動画2本（休んでいる呼吸／しっぽを巻き直す）

1. Grok で **新しいチャット** を開く。このチャットは W6 だけに使う
2. 下の「止め絵」にある2枚を、リンクから開いて保存する（iPhone は画像を長押し →「"写真"に保存」。Mac は右クリック →「名前を付けて画像を保存」）。**アプリの寝姿の絵は添えない**（目を閉じて描いてあり、本物と違う）
3. Grok の添付（＋）から、**1枚目 → 2枚目の順** に添える
4. 「止め絵」のプロンプトを枠ごとコピーして貼り、送る。比率を選べるなら **9:16（縦）**
5. 出た絵から1枚選ぶ。**目が開いていて、瞳が細い縦の線になっている絵** を選ぶ（目を閉じた絵は選ばない）。ほかの基準は下の「引き直しの目安」
6. 選んだ絵で「動画にする」を押し、「動画1」のプロンプトを貼って作る。長さを選べるなら長いほう
7. 5 で選んだ同じ止め絵に戻り、「動画2」も同じように作る。**途中でまばたき・目を閉じた動画は使わない**
8. このチャットの共有リンクを Claude に渡す

#### 止め絵

添える絵（この順で）
1. 昼の板 → [stage-day.jpg](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/stage-day.imageset/stage-day.jpg)
2. おぼろ → [hero-crested.png](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/app/Resources/Assets.xcassets/hero-crested.imageset/hero-crested.png)

```text
Close-up observation shot, vertical 9:16, of the horizontal wooden branch on the wall in the café of the first attached image (daytime). The crested gecko from the second attached image is resting on top of the branch: body pressed flat along it, legs folded close, head lowered onto the branch, tail curled beside its body along the branch. Its eyes are OPEN – crested geckos have no eyelids – with the pupils narrowed to thin wavy vertical slits in the daylight. Pale body with soft markings, exactly like the second attached image. A few small leaves at the end of the branch.
Daylight from the round window on the left falls softly across the branch; behind, the warm wooden plank wall.
FRAMING: the animal's body centre at 50% width and 46% height, the animal about 60–65% of the image width, the surface it rests on running level across the frame just below it. The background is drawn simpler, a little darker and less saturated than the animal, so the animal is the brightest and most detailed thing. Bottom 25%: only calm surface (text will sit there). Top 8% and the left and right 5%: nothing important. No other animals, no people, no text.
STYLE: original hand-drawn Japanese mobile-game character art, crisp cel shading. Thick, even, dark chocolate-brown outline (#2B1A12) around every shape, thinner inner lines. Flat colors with exactly one hard-edged shadow tone and one small hard highlight per area. Warm, saturated palette. Chunky readable silhouettes, big expressive eyes with a simple two-tone shine. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO pink blush on the cheeks, NO glossy 3D render, NO pastel rainbow or holographic colors. No text, no letters, no logo, no watermark, no border.
```

#### 動画1：休んでいる呼吸

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Almost completely still, resting. Only slow, gentle breathing. The pupils stay thin slits; the eyes stay open and never blink. A small leaf trembles very slightly in the light. Never hangs head-down, the tail never flops over its body.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

#### 動画2：しっぽを巻き直す

元の絵：手順5で選んだ止め絵から「動画にする」

```text
Resting. Once, the tip of the tail curls a little tighter around the branch and relaxes again. The eyes stay open and never blink. Never hangs head-down.
LOOP: Camera locked: no zoom, no pan, no shake, no cut. The animal stays in place and ends in exactly the same pose as the first frame, so the clip can loop. The background moves only a tiny bit. Keep the thick dark outline and flat cel shading in every frame. No morphing, no extra limbs, no new objects, no text.
```

---

## 引き直しの目安（止め絵・動画とも）

- 顔と模様が添えた絵と違う（とろびの青い点、かすれの黒い点、おぼろのまつ毛）
- おぼろが目を閉じた・まばたきした。寝ている動画で目が開いた（おぼろの昼を除く）
- 歩いた、向きが変わった、体が枠から出た。動くのは呼吸と仕草1つまで
- カメラが動いた、背景が流れた、新しい物が出た
- 最初と最後の姿勢が大きくずれた（1秒溶かしても二重に見える）
- 光が時間帯と合わない（とろびの寝る動画でランプが点いている、など）

## 取り込み

**ふつうは、各チャットの共有リンクを Claude に渡すだけでよい。** 取ってきて、目で確かめて、つないでアプリに入れる。

自分で入れるときは、Grok から保存した動画を `art/grok/pack6/` に置き、`app/` で次を打つ。
並べた順につなぎ、最後を最初へ溶かして1本のループにする。9:16 の 1008×1792 に合わせ、音は捨てる。
入れると xcodegen が走り、次のビルドから出る。

```sh
uv run python -I tools/import-watch.py bearded awake breath.mp4 wave.mp4 breath.mp4 look.mp4
uv run python -I tools/import-watch.py crested sleep breath.mp4 tail.mp4
uv run python -I tools/import-watch.py leopard awake breath.mp4 --out /tmp/try.mp4   # 試すだけ（入れない）
```

試し撮り：`-watch <種> -noopen` で起動すると、すぐ寄る。

## 出典

2026-12-12 に、ウェブ検索を調べ役に任せて集めた。上の「見せる・見せない」はその報告から書いた。
文と出典の1対1の対応は取っていない。周期や秒数は未確認。

- とろび：[aquarhythm](https://aquarhythm.blog/bearded-dragon-7-auditorium/)・[matchthebait（寝姿）](https://matchthebait.com/beardeddragon-nezo/)・[reptiles.work（寝る時間）](https://reptiles.work/tokage/futoagohige/sleep-time/)・[beardeddragonsworld](https://beardeddragonsworld.com/?p=28227)
- かすれ：[naojoetai（表情1）](https://naojoetai.com/reopard-gecko-action-facial-expression/)・[naojoetai（表情2）](https://naojoetai.com/reopard-gecko-action-facial-expression2/)・[mygekkoblog（寝方）](https://mygekkoblog.com/blog/leopa-sleeping)・[thebeardeddragon.org（ふるまい）](https://thebeardeddragon.org/leopard-gecko/behavior)・[white-frogs](https://white-frogs.com/lizard/13865/)・[vivopets](https://vivopets.com/?p=3620)・[Wikipedia: Leopard gecko](https://en.wikipedia.org/wiki/Leopard_gecko)
- おぼろ：[キョーリン](https://www.kyorin-net.co.jp/extra/ex_about_07.html)・[TCA 東京ECO 動物海洋専門学校](https://www.tcaeco.ac.jp/contents/animalbook/crested-gecko/)・[ガシャポン（だんごむし）](https://gashapon.jp/dangomushi/special/adv_crestedgecko/)・[thevetdesk（夜行性）](https://thevetdesk.com/pet-lifestyle/geckos/are-crested-geckos-nocturnal)・[Wikipedia: Crested gecko](https://en.wikipedia.org/wiki/Crested_gecko)
