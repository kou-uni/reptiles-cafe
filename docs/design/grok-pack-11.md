# Grok パック11 — 開店のムービー（約2秒）

> 「オープニンングは、Grokでムービーで作り直そう。デザインして？完璧にしてほしい。最初の気持ちをあげる重要なところだから。以前に渡したポケポケのプロモ動画とかを参考にして？ほんの２秒くらいじゃん？すごくワクワクするようなプロの設計をしてほしい。」（2026-12-14）

## 設計

**一言で：アイコンの3匹が息をして、後ろから陽だまりが広がって店になり、3匹がこちらへ跳んで、白い光の中で店に入る。**

参考動画の分析（[staging-reference.md](staging-reference.md)）の「格好良さの正体」から、2秒に入る4つを使う。

| 使う型 | 参考での形 | うちでの形 |
|---|---|---|
| 侵食で変える | 輪の内側だけ新しい背景に置き換わり、境目が見える（A 4.5–6.9） | 3匹の後ろから金色の陽だまりが円で広がり、空色→桃色の地を食べて、中が店になる |
| 遷移が性格を語る | 電気なら稲妻、月の子なら割れる月 | 爬虫類なので **バスキングライトの陽だまり**。この子たちにとって一番うれしい光 |
| キャラが手前へ来る | 段ごとに大きくなり、額をはみ出す | 最後に3匹がこちらへ跳んで、画面いっぱいになる |
| 白の中で差し替える | 白飛び 0.3〜0.6秒の中で絵を替える | 白い光で終わり、その白の中でアプリの部屋に替える。部屋では3匹が跳ねて迎える（作り済み） |

### 2秒の割り付け（仕上がり）

| 時刻 | 起きること | 素材 |
|---|---|---|
| 0.00–0.35 | 3匹がまばたきし、少し身をかがめる（溜め） | Grok 0.0–0.8 を詰める |
| 0.35–1.20 | 後ろに金の輪 → 円が広がって店になる。境目の金の線が見えている | Grok 0.8–3.0 を約2.5倍速 |
| 0.90–1.70 | 「爬虫類カフェ」を下に大きく（決め） | **アプリが字を重ねる**（Grok の字は崩れる） |
| 1.20–1.75 | 3匹がこちらへ跳ぶ。カメラも寄る | Grok 3.0–3.6 |
| 1.75–2.00 | 白い光 → アプリの部屋へ。3匹が跳ねて迎える | Grok 3.6– の白 → アプリ |

Grok の拍が秒どおりに来ることはまず無い。**出てきた動画をコマで見てから、切る所と速さを決める。** 上は狙い。

### アプリでの出し方

- 起動画面（#E3D7E9）→ 動画の1コマ目を静止画で先に出す → 再生。黒い一瞬を出さない
- **音は出さない。** 電車でも開くため。手ごたえは振動で：輪が出た瞬間に軽く、白い光で中くらい
- どこを押しても、すぐ白い光へ飛んで部屋に入る
- 出すのは起動時と、3時間あけて戻ったときだけ（今と同じ）。動きを減らす設定では1コマ目をそっと消す
- 書き出し：縦 1080×1920、30コマ/秒、H.264、1MB 前後

## O1　開店のムービー

1. 新しいチャットを開き、下の絵（1コマ目）を添える。**動画（Imagine）で、縦長・6秒**
2. プロンプトを貼って送る
3. 見るところ：3匹の顔と色が最後まで崩れない／金の円の境目が見えている時間がある／円の中が店になる／最後が白で終わる／字が出ていない

添える絵（1コマ目） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack11/start-frame.png

<img src="../../art/grok/pack11/start-frame.png" width="270" alt="1コマ目">

```
Animate this picture as a short, joyful mobile game opening. Keep the exact same flat cel-shaded cartoon style, the clean dark outlines and the white sticker edges. Keep all three characters exactly as drawn for the whole video: the orange bearded dragon on the left with its hand raised, the cream crested gecko upside-down at the top right, and the white leopard gecko with black spots lying at the bottom right. Same faces, same colors, same proportions, same positions at the start.

0 to 0.8 seconds: the three are alive. They blink once together, breathe, and crouch slightly as if about to jump.
0.8 to 1.6 seconds: behind them, a small circle of warm golden sunlight appears and grows into a bright ring. The bearded dragon waves its raised hand, the crested gecko wiggles its toes, the leopard gecko lifts its head and smiles wider.
1.6 to 3.0 seconds: the golden circle expands outward from behind them until it fills the whole frame. Inside the circle, the pastel background becomes a cozy reptile cafe: warm wooden shelves, leafy green plants, a glowing heat lamp, soft amber light. The edge of the circle is a crisp, bright golden line. Outside the circle the pastel blue-to-pink gradient stays until the circle covers it.
3.0 to 3.6 seconds: the three jump forward toward the camera together, getting bigger, while the camera pushes in quickly.
3.6 to 4.0 seconds: a soft warm white flash fills the whole frame.
4.0 to 6.0 seconds: the frame stays warm white.

Bouncy, snappy, playful motion with anticipation and overshoot, like a premium mobile game intro. No text, no letters, no logo, no extra animals, no people. Do not redesign the characters.
```

### O1 の1本目（12/14）

`art/grok/pack11/got-o1-1.mp4`（共有リンクから取れたのは 384×736）。陽だまりの円が広がって店になる所・3匹が跳ぶ所・白で終わる所は狙いどおり。
**おぼろ（クレス）の尻尾の先が、平らに切れている。** 元の絵（W7）で尻尾の先が枠の外にあったため。1コマ目の尻尾を描き足してから、もう一度動かす（O0）。

## O0　1コマ目の尻尾を描き足す（O1 の前に・同じチャットで続けて動画にする）

> **済み（12/15）：** 尻尾を描き足した絵を `start-frame.png` の正にした（本人「尻尾があるやつを正にして欲しい」）。尻尾の切れた元の絵は git の履歴にだけある。以下は経緯として残す。

1. 新しいチャットを開き、1コマ目を添える
2. プロンプトを貼って送る。できた絵の、おぼろの尻尾が丸い先で終わっているか・他が変わっていないかを見る
3. 良ければ、**その絵から動画を作る**（Imagine・縦長・6秒）。プロンプトは O1 をそのまま
4. 出来た動画は、Grok の画面の保存ボタンから**元の大きさで**落とす（共有リンクからは小さいのしか取れない）

添える絵（1コマ目） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack11/start-frame.png

```
Edit this picture. The tail of the cream crested gecko at the top right is cut off flat at its top end. Complete it: continue the tail upward and let it curl gently to the right, ending in a soft rounded tip, fully inside the picture with clear space around it. Same cream color, same light brown spots, same spiky yellow crest along its edge, same dark outline and the same white sticker edge. Keep everything else exactly the same: the three characters, their faces, poses, positions and sizes, and the blue-to-pink background. No text.
```

### O1 の2本目（12/14・本人「いい感じなので、これをベースに」）

`art/grok/pack11/got-o1-2.mp4`。後ろ足と丸い尻尾の先がある1コマ目から。金の円は画面いっぱいにはならず、**丸窓として止まる**（上下に空色→桃色が残る）。これはこれで良い：アイコンの丸窓、店の名前を下に置く場所ができる。

拍（元の動画の秒）：まばたき・ウインク 1.2–2.6／金の種 3.0／円が広がる 3.4–4.5／丸窓で待つ 4.5–5.35（使わない）／跳ぶ 5.35–5.65／白 5.7–5.9／最後の数コマは黒（使わない）

**2秒の切り方（試し：`art/grok/pack11/opening-cut-preview.mp4`、1.97秒）**

| 仕上がり | 元 | 速さ |
|---|---|---|
| 0.00–0.50 | 2.2–3.0（おぼろのウインク→種） | 1.6倍 |
| 0.50–1.44 | 3.0–4.5（円が広がって店） | 1.6倍 |
| 1.44–1.97 | 5.35–5.90（跳ぶ→白） | 等速 |

- 「reptiles cafe」（小文字・M PLUS Rounded 1c Black。12/14 本人「爬虫類カフェという文字を reptiles cafe にしようか」）は下の桃色に、0.55 から出して 1.4 で引く（アプリが重ねる。試しは同じ書体で焼き込んだ）
- 最後の白は (252,250,235)。アプリはこの色から部屋へ溶かす
- **共有リンクから取れるのは 384×736。** 実機では3倍に引き伸ばしてぼける。Grok の保存ボタンで元の大きさを落としてから本番にする

## 名前（12/14 本人「文字の出し方をもっと、ちゃんとプロっぽく。単純すぎる」）

**店の看板に灯がともる。** 3匹の後ろの金の円と同じ光で、字が灯ってから落ち着く。焼き込みは `app/tools/opening-title.py`（高画質の動画が来たら `--width 1080` で同じものが出る）。

- 組み：大きく **Reptiles**（M PLUS Rounded 1c Black）、下に字間を開けた **C A F E**、その左右に金の罫。字は濃い焦げ茶（明るさ約41）に白い縁と外の細い線、下に柔らかい影
- 0.55–1.12 Reptiles：1字ずつ左から 0.03 秒ずらし、金色に灯った字が 0.36 秒で焦げ茶になる（字は動かさない。motion-craft の reveal の曲線）
- 0.92 金の罫が中央から左右へ 0.23 秒で伸びる → 1.00 CAFE が同じように灯る
- 1.32 止まって 0.2 秒で、R の肩に閃きが1つ（一瞬で最大、0.05 秒保って 0.27 秒で消える）
- 1.60 3匹が跳んで来たら、1コマだけ横に伸びて消える
- 金の円の下端（画面の約 0.81）より下に置き、円とかぶらない

## S1　看板の絵（12/15 本人「看板はもう少しでかい方がいい。看板にするなら看板の絵をちゃんと書きたい」）

- Grok には**字のない板だけ**を描かせる。字はこちらで M PLUS Rounded で入れる（綴りが崩れない・1字ずつ金に灯る出し方を残せる）
- 大きさ：いまの見本は画面幅の約43%。**約75%** に上げ、金の輪の下端に鎖で下げる
- 地はマゼンタで切り抜く（板・金・真鍮にマゼンタは無い）

1. 新しいチャットを開き、1コマ目を添える（絵柄と金の色を合わせるためだけ）
2. プロンプトを貼って送る。見るのは：板に字や絵が入っていないか／鎖が上の端まで届いているか／線が閉じているか
3. 良いものを、画像の保存ボタンから元の大きさで落とす

添える絵（1コマ目） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack11/start-frame.png

```
Draw one hanging shop sign, alone, in the same hand-drawn cartoon style as the attached picture: thick dark-brown outlines, flat colors with simple soft shading, not realistic. Use the attached picture only for the style and for the warm gold color of its round frame; do not draw any of its characters or its frame.

The sign is a wide wooden board, about two and a half times as wide as it is tall, with gently rounded corners and a little visible thickness at the bottom edge. The board is dark walnut wood (#3A2418) with a few soft wood-grain lines. A thin brass trim (#A97C3C) runs just inside the edge, with a small brass nail head in each corner. A thin warm highlight runs along the top edge of the board, as if a lamp above is shining on it.

Two short warm-gold chains go straight up from the top left and top right of the board and end in small open rings touching the top edge of the picture, so the sign can hang from something above it.

The face of the board is completely empty: no text, no letters, no numbers, no logos, no pictures, no symbols. Leave the middle plain so lettering can be added later.

Front view, flat, centered, not tilted. The board fills about 80 percent of the picture width. Make the picture wide, about twice as wide as it is tall.

Background: one flat, solid magenta (#FF00FF), edge to edge, with no shadow, no texture and no gradient. Nothing in the sign is magenta or pink. Keep every dark-brown outline closed so the sign can be cut out cleanly. No characters, no plants, no glow, no blur.
```

### S1 の1枚目（12/15）→ はめた見本

`art/grok/pack11/sign-preview.jpg`（道具 `app/tools/sign-board.py`、字入りの看板 `sign-lettered.png`）。板の中ほどの帯を抜いて横長にし、字は金（#FFE28A→#F0A830）を板に彫った姿。
- **推しは B：輪の絵を縮めて上へ寄せ、看板を幅80%で下げる。** いまの動画のまま（A）だと看板が下の端に寄って小さい
- B には**輪が画面の幅に収まり、下 1/4 が空いた1コマ目**が要る（いまの動画は輪が左右で切れている）。次の O1 を作り直すときの条件にする

## S2　看板の出し方：ゲームのようにキラキラ（12/15 本人「看板含めてデザインスキル使って、ゲームとしてすごくキラキラさせてね」）

motion-craft の決まりで組む。**相手が感じること：「お店が開いた！」** 光は一瞬で最大・ゆっくり消える。止まってから飾りが順に来る。跳ねるのは看板の1回だけ。時刻は2秒の切り出しの中の秒。

| 時刻 | 起きること | 決まり |
|---|---|---|
| 0.40–0.62 | 看板が鎖ごと上から下りて、止まる | 曲線 (0.16,1,0.3,1)。止まった1コマだけ 1.06 倍 → 0.05 秒で 1.0（跳ねはこの1回だけ）。鎖は揺らし続けない |
| 0.62 | 止まった手ごたえ | 振動・軽 |
| 0.82–1.10 | Reptiles が左から1字ずつ灯る | 0.03 秒ずらし。字は動かさず、かぶった明るい金の幕が 0.36 秒で引いて金の字が出る。灯った字の上の端に小さな光の粒が1つずつ（一瞬で最大、0.05 秒保って 0.27 秒で消える）→ 光が左から右へ走って見える |
| 1.02–1.25 | 金の罫が中央から左右へ伸び、CAFE が灯る | 0.23 秒 |
| 1.12–1.42 | 真鍮の縁を、光が1周走る | 0.30 秒。glint.js の縁のハイライトと同じ |
| 1.28–1.40 | 四隅の鋲が順に光る | 0.04 秒ずつずらし。各々一瞬で最大 → 0.27 秒で消える |
| 1.32 | R の肩に大きい閃き | 丸い光＋横に細い光の線。四芒星は使わない（参考作品の見た目） |
| 1.32–1.80 | 看板の上の端から、金の粒が10ほど立ちのぼって消える | 40〜80px 上へ、0.5 秒で消える。数は増やさない |
| 1.60 | 3匹が跳んで来たら、看板は1コマだけ縦に伸びて消える | 白い光で画面ぜんぶを光らせない（本人に外された） |

焼き込みは `opening-title.py` を看板版に作り替えて行う（字の灯り方・閃きの曲線はそのまま流用）。

### S2 を作った（12/15）

道具 `app/tools/opening-sign.py`、見本 `art/grok/pack11/opening-sign-preview.mp4`（いまの動画 got-o1-2 から、2.2 秒）。輪が最後まで育ち続けるので、看板は**輪の後ろから鎖で下がり、輪の育ちとは別に止まる**（止まってから飾りを順に出すため）。表の時刻は、輪が出る 0.87 秒に合わせて約 0.6 秒うしろへずらした（道具の頭に数字がある）。
- 残る傷：いまの動画は輪と、ひげの尻尾が画面の左右で切れているので、縮めると切れ目が見える（端はぼかしてある）。→ O2 で撮り直す

## O2　輪が画面に収まる撮り直し（B のため）

1コマ目を縮めて上へ寄せた `start-frame-b.png` を元にする。先に、左で切れているひげの尻尾を描き足す（O2a）。そのあと同じチャットで動画にする（O2b、O1 のプロンプトに「輪は画面の幅に収まる・下 1/4 は空ける」を足したもの）。

### O2a　ひげの尻尾を描き足す

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack11/start-frame-b.png

```
Edit this picture. The tail of the orange bearded dragon on the left is cut off flat at its left end. Complete it: continue the tail to the left and let it curve gently downward and back toward the body, ending in a pointed tip, fully inside the picture with clear space around it. Same orange color, same dark spots and blue-grey patches, same spiky edge, same dark outline and the same white sticker edge. Keep everything else exactly the same: the three characters, their faces, poses, positions and sizes, every foot and leg, and the blue-to-pink background with its empty space above and below. No text.
```

O2a の結果（12/15 本人「これでいいね」）を `start-frame-b.png` の正にした。陽だまりの地と看板を重ねた静止の見本：`start-frame-b-sign.jpg`。

### O2b　動画にする（O2a と同じチャットで続けて。Imagine・縦長・6秒）

見るところ：輪が最後まで画面の左右に収まる／輪が育ち切って止まる時間がある／下 1/4 が空いたまま／字・看板が出ていない／3匹が崩れない。地は空色→桃色のまま（こちらで陽だまりに塗り替える。地の色で切り抜くため、生成りにはしない）。保存ボタンから元の大きさで落とす。

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack11/start-frame-b.png

```
Animate this picture as a short, joyful mobile game opening. Keep the exact same flat cel-shaded cartoon style, the clean dark outlines and the white sticker edges. Keep all three characters exactly as drawn for the whole video: the orange bearded dragon on the left with its hand raised and its long curved tail, the cream crested gecko upside-down at the top right, and the white leopard gecko with black spots lying at the bottom right. Same faces, same colors, same proportions, same positions at the start. The camera does not move until 3.0 seconds.

0 to 0.8 seconds: the three are alive. They blink once together, breathe, and crouch slightly as if about to jump.
0.8 to 1.6 seconds: behind them, a small circle of warm golden sunlight appears and grows into a bright golden ring. The bearded dragon waves its raised hand, the crested gecko wiggles its toes, the leopard gecko lifts its head and smiles wider.
1.6 to 3.0 seconds: the golden ring grows until it frames all three characters, then stops. At its biggest the ring is about 90 percent of the picture width, its center is at the characters, and the whole ring always stays inside the picture with pastel space on the left, right, top and bottom. Inside the ring, the background becomes a cozy reptile cafe: warm wooden shelves, leafy green plants, a glowing heat lamp, soft amber light. The ring is a crisp, bright golden band. Outside the ring the pastel blue-to-pink gradient stays plain and empty. The lowest quarter of the picture stays plain pastel with nothing in it.
3.0 to 3.6 seconds: the three jump forward toward the camera together, getting bigger, while the camera pushes in quickly.
3.6 to 4.0 seconds: a soft warm white flash fills the whole frame.
4.0 to 6.0 seconds: the frame stays warm white.

Bouncy, snappy, playful motion with anticipation and overshoot, like a premium mobile game intro. No text, no letters, no logo, no sign, no extra animals, no people. Do not redesign the characters.
```
