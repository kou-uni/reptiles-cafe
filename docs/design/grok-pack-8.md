# Grok パック8 — 舞台を3枚に分ける（部屋・窓の外・ダウンライト）

> **12/13：舞台を全部パーツに分けることにした。続きは [grok-pack-9.md](grok-pack-9.md)。** このパックは、3枚に分けた段階の記録として残す。

2026-12-13 本人：「ダウンライトだけ別で描かせるか」「棒がもっと低くないとだめかな」「背景の絵は差し替えられるように切り抜いてもらうって手もある」「背景の絵とは、窓の外の風景のこと」

**使い方。** L1・L3・L5 は互いに関係ないので、どれからでもよい。L2 は L1 の絵から、L4 は L3 の絵から作る。L6・L7 は、L3・L4 が決まってから。
プロンプトはどれも全文が1つの枠に入っている。枠ごとコピーして貼るだけで足りる（後ろに付け足すものは無い）。添える絵は、プロンプトのすぐ上の直リンクから開いて保存する。
できたら、気に入った1枚（1本）ごとに Grok の共有リンクを送る。抜く・重ねる・寄りを決めるのは、こちらでやる。

## 3枚に分ける理由

2回目の昼の絵（[grok-pack-7.md](grok-pack-7.md) の P1b で作った絵）に3匹を重ね、寄り 1.0倍と 1.15倍の画面にして見た（下の「2回目の昼の絵を見て」）。

- **ダウンライトは別の部品にする。** 寄ると、絵の中のライトは見出しの裏に隠れる。別の部品なら、寄りに関係なく見出しのすぐ下に置ける。夜の光の筋はアプリが描く（固い形の光。[art-direction.md](art-direction.md)）。押したときの光の返事（#20）にも使える
- **窓の外は差し替える。** 部屋の窓ガラスを抜き、その奥に窓の外の絵を置く。昼と夜で入れ替えるのは窓の外と部屋の明るさだけなので、物の位置がずれない。傾けたとき、窓の外を部屋より小さく動かすと奥行きが出る。雲や窓の灯りは、窓の外だけを動画にすれば足りる
- **枝を下げる。** いまの枝（縦 35%）だと、寄り 1.15倍でおぼろの頭が見出しすれすれになる。縦 42% まで下げると、3匹がまとまり、上に余裕ができる

**抜き色はマゼンタ（#FF00FF）。** Grok は透明を出せないので、抜くところをマゼンタ一色で塗ってもらい、こちらで抜く。緑は葉と混ざるので使わない。抜けるかどうかは、まだ試していない。

## 2回目の昼の絵を見て（12/13）

- **大きさは合った。** 石はとろびより広く、シェルターはかすれより大きい。3匹を絵の幅の約4分の1にすると、小物に見合う
- **寄りは 1.15倍が上限。** 横は、石の左とシェルターの右が少し切れ、おぼろの右手が画面の端すれすれ。このとき3匹は、いまの約1.15倍（とろびの高さ 約154pt）。画面での伸びは約1.7倍で、いまと同じ
- **1.0倍なら、ダウンライトは見えるが、3匹はいまと同じ大きさ**
- 枝は頼んだ 31% より低い約35%、カウンターの前の縁は 70% より低い約74% に出た（目で測った）。かすれの足元は、記録の札の上端すれすれ

---

## L1　部屋・昼（2回目の絵を直す）

1. 下の絵（2回目の昼の絵）を保存する
2. Grok で **新しいチャット** を開き、保存した絵を添える。比率は **9:16**
3. 下の枠をコピーして貼り、送る
4. 見るところ：窓ガラスの部分が全部マゼンタ一色／窓の前の物（ランプ・左の植物・枝の左端）は元の色のまま／天井のレールとスポットライトが無い／枝が少し下がり、その上が空いている／ほかの物が動いていない
5. 選んだ1枚の共有リンクを送る。L2 はこの絵から作る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
Edit this image. Keep the drawing style, the camera, the colors and every object exactly the same – the counter, the slate stone, the black lamp, the cork hide, the shelf wall, all the plants and the black window frames do not change. Change only these three things:
1) Remove the black light rail, its cables and its three spotlights completely, as if they were never there.
2) Move the wooden branch down, so that its top is at about 42% from the top of the image. Keep its length, its thickness and its flat top. Keep the space above it completely empty, with only dark-green leaves behind it.
3) Fill all of the window glass – everything seen through the window: the sky, the clouds, the towers and the trees – with one flat, solid, pure magenta color (#FF00FF), with no texture, no shading and no reflections. Keep the black window frames and mullions. Everything standing in front of the window – the lamp, the plants and the end of the branch – stays exactly as it is, in its own colors.
No characters, no animals, no people, no text.
```

---

## L2　部屋・夜（L1 の絵を夜にする）

1. L1 と **同じチャットで続ける**。L1 で選んだ絵を開いて **「編集」**
2. 下の枠をコピーして貼り、送る
3. 見るところ：窓ガラスがマゼンタのまま／物の位置が L1 と同じ（交互に見比べる）／ランプが消えている／枝とシェルターの後ろが暗い
4. 選んだ1枚の共有リンクを送る

添える絵 → L1 で選んだ絵（Grok の中にある。まだリポジトリに無い）

```
Edit this image. Keep the camera, the layout, every object, every outline and every position exactly the same. The magenta window glass does not change at all: it stays flat, solid, pure bright magenta (#FF00FF). Change only the time of day to a calm night inside the room:
1) the heat lamp is switched OFF – its dome is dark and there is no light under it;
2) the room is dim: the walls, the counter, the shelf wall and the plants become darker and cooler, with a thin cool-blue rim of moonlight on the edges that face the window; a warm amber strip light glows under each walnut shelf;
3) cool blue moonlight from the window falls on the counter as large hard-edged, window-shaped patches;
4) the wall and the plants directly behind the cork hide and behind the branch stay dark, so small white animals placed there later will stand out.
No lights hanging from the ceiling. No characters, no animals, no people, no text. Same drawing style: outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone, light as flat hard-edged shapes, NO soft gradients, NO glow, NO bokeh.
```

夜の部屋に、天井のライトは描かせない。夜に灯るスポットライトの光（かすれ・おぼろの場所）は、アプリが描く。ヒートランプを消すのは、本物のフトアゴが夜は消灯して寝るため（[grok-pack-6.md](grok-pack-6.md) の動きの約束と揃える）。

---

## L3　窓の外・昼

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄と街の感じを揃えるためだけ）。比率は **9:16**
2. 下の枠をコピーして貼り、送る
3. 見るところ：窓枠・部屋が無い／下半分にマンションの上の方、上半分が空／木と地面が無い／線と塗りが部屋と同じ型
4. 選んだ1枚の共有リンクを送る。L4 はこの絵から作る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
Background art for a mobile game, vertical 9:16, in exactly the drawing style of the attached image. Draw ONLY the city view outside its window: NO window, NO window frame, NO room, NO plants. Use the attached image only for the drawing style and for the kind of city.
The view from a very high floor, about the 40th floor, looking straight across a modern city on a bright sunny day. In the lower half of the picture: the UPPER floors and rooftops of several high-rise apartment towers, with clean glass and white balconies. The nearest tower stands on the right and is a little bigger; the others get smaller and paler toward the horizon. In the upper half: lots of open clear blue sky with a few soft white clouds. No trees and no ground. Keep the towers simple, with few window lines. A generic city: no famous landmarks, no signs.
STYLE: original hand-drawn Japanese mobile-game background art, crisp cel shading. Every shape has a clean outline drawn in a darker shade of its own color – never black. Flat colors with exactly one hard-edged shadow tone per area. NO watercolor, NO airbrush, NO soft gradients, NO glow, NO bokeh, NO glossy 3D render. No characters, no people, no birds, no text, no letters, no logo, no watermark, no border.
```

---

## L4　窓の外・夜（L3 の絵を夜にする）

1. L3 と **同じチャットで続ける**。L3 で選んだ絵を開いて **「編集」**
2. 下の枠をコピーして貼り、送る
3. 見るところ：マンションの形と位置が L3 と同じ／窓の灯りが小さく、平らな色
4. 選んだ1枚の共有リンクを送る。L7 はこの絵から作る

添える絵 → L3 で選んだ絵（Grok の中にある。まだリポジトリに無い）

```
Edit this image. Keep the camera, the towers, their shapes and their positions exactly the same. Change only the time to a calm night: a deep navy night sky with a thin crescent moon and a few small stars; the towers become dark blue silhouettes with many small flat lit windows in warm yellow and a few in cool white, and a small red aviation light on top of each tall tower. No characters, no people, no text. Same drawing style: outlines in a darker shade of each shape's own color, flat cel shading, hard-edged shapes, NO soft gradients, NO glow, NO bokeh.
```

---

## L5　ダウンライト（別の部品）

1. Grok で **新しいチャット** を開き、下の絵を添える（絵柄を揃えるためだけ）。比率は **16:9**
2. 下の枠をコピーして貼り、送る
3. 見るところ：背景がマゼンタ一色／レールが絵の横の真ん中3分の1ほど／ライトが3つで、消えている／光の筋が無い
4. 選んだ1枚の共有リンクを送る

添える絵 → [day-try2.jpg（2回目の昼の絵）](https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack7/day-try2.jpg)

```
A single game sprite on a flat, solid, pure magenta background (#FF00FF), with no texture, no shadow and no floor. Horizontal 16:9. A slim matte-black ceiling light rail seen straight from the front, running horizontally across the middle of the picture, hanging from two thin black cables that go straight up to the top edge. The rail is small: it spans only the middle third of the picture's width. Three small modern black spotlights hang from the rail, evenly spaced and switched off: the left one points straight down, the middle one points down and to the right, the right one points to the right. Same drawing style as the attached image: clean outlines in a darker shade of each shape's own color, flat cel shading with one hard-edged shadow tone and one small hard highlight. Nothing else in the picture: no ceiling, no wall, no light beams, no text.
```

光の向きは、ライトの位置から見た3匹の場所に合わせた（左＝石、真ん中＝シェルター、右＝枝）。

---

## L6　窓の外・昼の動画（L3 が決まってから）

部屋は止め絵のまま、窓の外だけを動かす。

1. L3 で選んだ絵を開き、**「動画にする」**。長さ **6秒**
2. 下の枠をコピーして貼り、送る
3. カメラと建物が動かず、何も現れない1本を選ぶ。最初と最後のコマが同じに見えること
4. 共有リンクを送る

添える絵 → L3 で選んだ絵

```
Very subtle ambient loop of this sky view: soft white clouds drift slowly from left to right behind the towers. The towers do not move. Camera locked. No characters, no birds, no airplanes. Seamless loop. Keep the flat cel shading.
```

---

## L7　窓の外・夜の動画（L4 が決まってから）

1. L4 で選んだ絵を開き、**「動画にする」**。長さ **6秒**
2. 下の枠をコピーして貼り、送る
3. カメラと建物が動かず、何も現れない1本を選ぶ。最初と最後のコマが同じに見えること
4. 共有リンクを送る

添える絵 → L4 で選んだ絵

```
Very subtle ambient loop of this night view: a few of the small lit windows in the towers switch on and off slowly, the red aviation lights on top of the towers blink slowly, one tiny airplane light crosses the sky far away. The towers do not move. Camera locked. Seamless loop. Keep the flat cel shading.
```

---

## 取り込み（こちらでやる）

| 来るもの | 置き場 | やること |
|---|---|---|
| L1・L2 | `Assets.xcassets/stage-room-day`・`stage-room-night` | マゼンタを抜いて透明にする（抜く道具を作る）。立ち位置と大きさ（`Stage.spot`）を測り直す |
| L3・L4 | `Assets.xcassets/stage-outside-day`・`stage-outside-night` | 部屋の奥に置く。傾けたときの動きを、部屋より小さくする |
| L6・L7 | `Resources/Video/stage-outside-day.mp4`・`stage-outside-night.mp4` | 窓の外を動画にする（止め絵は動画の最初のコマ） |
| L5 | `Assets.xcassets/stage-downlights` | マゼンタを抜く。見出しのすぐ下に置く。夜は、かすれ・おぼろの場所へ光の筋をアプリが描く |
| — | `CafeStage.swift` | 舞台を層に分ける（窓の外 → 部屋 → ダウンライトと光 → 3匹）。寄りは 1.15倍 |

パック7 の P2〜P4（部屋ごと夜にする絵と動画）は、このパックの L2・L4・L6・L7 に置き換えた。

## どう作ったか

2回目の昼の絵に3匹の立ち絵を重ね、アプリと同じ式（`Stage.plate`）で寄り 1.0倍・1.15倍の画面を作って見た（`app/tools/stage-preview.py`）。3枚に分けるのは本人の案。抜き色・枝の高さ・ライトの向きは、その図から決めた。プロンプトは、まだ Grok で試していない。
