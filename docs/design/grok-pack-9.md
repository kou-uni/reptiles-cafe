# Grok パック9 — 決まったフレームから、全部を描き分ける

> 「パーツ分けて、部屋、部屋の外の風景、バスクライト、およびステージ、シェルター、レオパが宿る木、スポットライト、観葉植物、全て分けよう。」
> 「今にこだわりすぎ。ゼロクリで考えてよ。僕の好みの背景を２、３。なお、絵のトーンを合わせることは必須」
> 「フレームのはじめはこれで良い」
> 「絵は絵で準備して君が合成するって意味」

<img src="../../art/grok/pack9/frame-2.jpg" width="240" alt="土台のフレーム">

**土台は、このフレーム1枚。** 本人が良いとした空の部屋（[元の絵](../../art/grok/pack9/frame-1.jpg)）に、こちらで2か所だけ手を入れた。棚の下2段の奥を、上の段と同じ濃い木にした（かすれ・おぼろは白いので、後ろを暗くする）。窓の上の壁を、濃い壁の色にした（ヘッダーの下に隠れる）。マゼンタは窓ガラスだけ。12/13、窓の真ん中の桟も窓ガラスにした（本人「窓の間のサッシも要らない」。[open-sash.py](../../app/tools/open-sash.py) で [frame-3](../../art/grok/pack9/frame-3.jpg) を作った。はめるときは frame-3 を使う）。

**絵は1枚ずつ別に描き、合成はこちらでやる。** 景色は景色だけ、パーツはマゼンタの上に1つだけの絵にする。描けたらここに貼ってくれれば、こちらでフレームにはめ、色をフレームに合わせて見せる。**描き方は2つ。** 窓の外は、3匹の絵柄（淡い水彩の上にやわらかい色鉛筆・細い茶色の線）に寄せ、色は明るく開放的にする（12/13 まで「少しくすんだ暖かい色」だった。本人「実際の写真よりも明るく開放的な雰囲気に」で変えた）。部屋とパーツは、フレームと同じアニメの背景画の言葉（線は各色の濃い色・影ははっきりした形）でそろえる。窓の外の直しが描けたら3匹と並べて見て、パーツも3匹の絵柄に寄せるかを決める。

**使い方。** どれも新しいチャットで1つずつ作る。絵を添えるのは、窓の外の直し（描いた絵）・写真から（ニューヨークは今の絵と写真、ほかは白い縦長の紙と写真）だけ。どれも、プロンプトのすぐ上に絵の直リンクがある。夜（O2・R2）と、消えている灯り（B2・S2）は Grok に描かせず、こちらで作る（同じものの別の状態を Grok に描かせると、形ごと変わるため。12/13）。

**順番。** ① 窓の外：4つ描けた → 直しも描けた（取り込み済み・3通りの置き方で並べた）→ 写真を下敷きに描き直す（候補を3枚ずつ並べた → 写真を選んだ → 3枚描けた。アラブはやめた）　② 選んだ3枚の夜：昼の絵からこちらで作った（§2。12/13 本人「この夜でok」）　③ 光・3匹の場所・植物の8本：描けた（12/13。11枚を部屋に仮に置いて並べた → [はめた絵](../../art/grok/pack9/compare-parts-room.jpg) → 本人の指示で直した → [2回目](../../art/grok/pack9/preview-parts-room.jpg)）　④ **いまはここ：** 置き場所を数字で決め、消えた灯り（B2・S2）と部屋の夜（R2）をこちらで作る。W1 は描き直さない（本人「部屋の奥の方から伸びてきている棒」「根元なしでいい」。木 b の横枝だけを使う）。

| 記号 | 何を描くか | 添える絵 |
|---|---|---|
| O-1〜O-4 | 窓の外の4案（景色だけ）— 描けた | なし |
| O-1〜O-4 直し | 4案の直し（建物を減らし、3匹の絵柄に寄せる）— 描けた | 描いた絵（直リンクあり） |
| O-3 直し2 | ハワイの太陽を消す | 直したハワイの絵（直リンクあり） |
| O-1〜O-4 写真から | 写真を手がかりに、明るく開放的に描き直す — 描けた（ニューヨーク・ハワイ・ギリシャ。アラブはやめた） | 写真（ニューヨークは今の絵も、ほかは白い縦長の紙も。直リンクあり） |
| O2 | 選んだ3枚の夜（ニューヨーク・ハワイ・ギリシャ）— 昼の絵からこちらで作った（Grok には描かせない） | — |
| R2 | 部屋・夜 — Grok には描かせない（フレームからこちらで作る） | — |
| B1・B2 | バスクライト（点いている・消えている）— B1 描けた（笠はこちらで黒に塗る）。B2 は B1 からこちらで作る | なし |
| S1・S2 | スポットライト1灯（点いている・消えている）— S1 描けた（2枚。a を使う）。S2 は S1 からこちらで作る | なし |
| T1 | とろびのステージ — 描けた | なし |
| H1 | かすれのシェルター — 描けた（こちらで少し暗く塗る） | なし |
| W1 | おぼろの木 — 描けた。木 b の横枝だけを棒にして使う（根元なし） | なし |
| P1・P2・P3 | 観葉植物（日なたの鉢・日かげの鉢・吊るす鉢）— 描けた（P3 は2枚。a を使う） | なし |

## 3匹の場所をこう決めた

- **とろび（火）は、窓の前のステージの上。** 赤茶の体は、明るい窓の前でいちばん映える。真上にバスクライト。ランプの傘はテラコッタで、とろびのカードの色
- **かすれ（墨）は、シェルターの入口の前。** 白と黒の体は、入口の暗がりを背にすると浮かぶ。シェルターは大きくし、入口を広くした。釉薬は墨にすみれを混ぜた色で、かすれのカードの色
- **おぼろ（朧）は、木の横枝の上。** 白い体の後ろに、棚の濃い木が来る。枝は木の真ん中より少し上。鉢は青緑で、おぼろのカードの色
- **植物は、日なたから日かげへ。** 窓の側（とろび）は乾いた土地の鉢、棚の側（おぼろ）は森の鉢。吊るす鉢で、画面の上の縁を飾る
- **光の形はアプリが描く。** バスクライトとスポットライトは器具だけ描き、光の当たる形・床の影はアプリで重ねる（固い形で、ぼかさない）

## 1. 窓の外 — 景色だけを4つ描く（はめるのはこちら）

> 「萌えないので、ニューヨークの大都会のど真ん中の高層アパート／アラブの超高級ホテルから見下ろす未来都市の高層階、砂漠も見えたりする風景／ハワイのリゾートホテルからのオーシャンビューからの風景／ギリシャの白い家が並ぶ海岸沿い」

前の3案（雲の上・湾岸の街・火・墨・朧の山）は、本人が描いて見たうえで、この4つに替えた。

> 「どれも建物が多すぎるのでそれぞれの図を自然にするように追加プロンプトを作って。さらに、今のキャラクターとトーンを合うようにプロンプトは工夫してください。」

<img src="../../art/grok/pack9/compare-views-1.jpg" width="640" alt="描いた4案を窓にはめた（アプリで見える範囲）">

**4つ描けた。** フレームの窓にはめ、アプリで見える範囲だけを切り出して並べた（上の暗い帯はヘッダーがかぶる所）。はめる道具は [compose-view.py](../../app/tools/compose-view.py)。どれも建物が多く、白い太陽の円があり、色が3匹より強い。

**直しで、3つを変える。** 建物は数えるほどにする。地平線を絵の真ん中あたりまで下げ、上半分を空にする。描き方を3匹の絵柄（淡い水彩の上にやわらかい色鉛筆・細い茶色の線・紙の目・少しくすんだ暖かい色）にする。絵柄の言葉は、3匹の絵（[とろび](../../art/grok/torobi.jpg)・[かすれ](../../art/grok/kasure.jpg)・[おぼろ](../../art/grok/oboro.jpg)）を見て選んだ。キャラの絵は添えず、言葉だけで寄せる（添えると、景色の中にキャラが入りこむおそれがある）。

**直しが描けた（4枚）。** [1 ニューヨーク](../../art/grok/pack9/view-1-ny-b.jpg)・[2 アラブ](../../art/grok/pack9/view-2-arab-b.jpg)・[3 ハワイ](../../art/grok/pack9/view-3-hawaii-b.jpg)・[4 ギリシャ](../../art/grok/pack9/view-4-greece-b.jpg)。建物が減り、3匹の絵柄に寄った。画角を見るため、3通りの置き方で窓にはめた。

<img src="../../art/grok/pack9/compare-views-2.jpg" width="640" alt="直しの4枚を3通りの置き方で窓にはめた（アプリで見える範囲）">

- **A 描いたまま**：絵を窓いっぱいに覆う大きさ。アプリは窓の右4分の3しか映さないので、絵の左の主役（ニューヨークの塔・ハワイの岬・アラブの左の塔）が切れる
- **B 地平線を部屋の目の高さに合わせる**：部屋の目の高さは y860 あたり（棚の板で推定：y600 の板は裏が、y960 の板は上の面が見える）。形としては正しいが、景色が窓の下に沈み、とろびの後ろに隠れる
- **C 絵をまるごと、アプリで見える窓の部分に収める（これにする）**：絵が全部見え、地平線は見える窓の上から4〜5割。部屋の目の高さにも A より近い。窓の隠れる所（左の端・ヘッダーの下）は、絵の端の色をのばして埋めた

**ハワイは太陽が描かれた。** C では左上に見えるので、下の「O-3 直し2」で消す。ニューヨークは塔が減ったが、低い屋根はまだ多い（選ぶなら、もう一度減らす直しを足す）。

### 写真から描き直す（描けた）

**12/13 描けた。** 本人「まぁこんなもんだろう」「ドバイは無しにする」。窓の外は、ニューヨーク・ハワイ・ギリシャの3つに決まった（アラブはやめた）。ニューヨークとハワイは、続けて貼られた2枚目に替えた（本人「こっちにして」。1枚目は view-1-ny-c.jpg・view-3-hawaii-c.jpg に残す）。使うのは view-1-ny-d.jpg・view-3-hawaii-d.jpg・view-4-greece-c.jpg。本人「OK、これで行こう」で、この3枚を置き方 C で使うと決まった。同じ会話で描かれて使わなかった5枚（ニューヨークとハワイの兄弟案1枚ずつ、ドバイ風のヤシの島3枚）は [unused/](../../art/grok/pack9/unused/) に置いた（12/13 の引き継ぎで /tmp から移した。画素はそのまま、Grok の埋め込み情報だけ外した）。

<img src="../../art/grok/pack9/view-1-ny-d.jpg" width="150" alt="ニューヨーク"> <img src="../../art/grok/pack9/view-3-hawaii-d.jpg" width="150" alt="ハワイ"> <img src="../../art/grok/pack9/view-4-greece-c.jpg" width="150" alt="ギリシャ">

窓にはめて並べた（置き方 C）→ [compare-views-3.jpg](../../art/grok/pack9/compare-views-3.jpg)。本人が Grok で手で描いてチャットに貼った絵（PNG 1008×1792）を、JPEG にして取り込んだ。ハワイ・ギリシャも縦長で、余白なしに描けている。ハワイは H1、ギリシャは G1（どちらも CC BY 2.0）を手がかりに描いたので、アプリに入れるときはクレジットに作者名を載せる（作者は [view-references.md](view-references.md)）。

> 「これらを忠実に、というより、実際の写真よりも明るく開放的な雰囲気にアレンジしてほしい。」
> 「ニューヨークの建物はこう言った建物を混ぜるようにしてほしい。元々の絵をベースにしてよい。アングルはN2に近い感じで」
> 「アラブはA3が近いね。もっと公園、オアシス感を出す（ここはファンタジー）だ　土感はあまり出したくない。」
> 「ハワイはH2のイメージがいいね、そして、道路や海沿いのホテルはH1のイメージがとてもいい。色は美しいH2のイメージが良くて真っ青な美しい空とエメラルドグリーンの海　パラソルとかもいいね。」
> 「G1の船の感じとか、白い建物とその間に緑があるのいいね。色の感じは、G3の色合いがいい。」

写真の候補と出典は [view-references.md](view-references.md)。写真は角度と中身の手がかりにだけ使い、写さずに、明るく開放的に描き直してもらう。どれも高い所から見下ろす角度で、地平線は上から3〜4割に置く（アプリの窓は縦長の帯なので、空から足もとまで縦に積める）。色は3匹より明るくなる。並べて強すぎたら、はめるときにこちらで彩度を少し落とす。H1・G1 の写真は CC BY 2.0 なので、使ったらアプリのクレジットに作者名を載せる。

**仕上がりの縦横は、1枚目に添えた絵に合わせて出る**（xAI の説明書「By default, the output aspect ratio follows the first input image」。アプリでも同じかは未確認）。写真はどれも横長なので、アラブ・ハワイ・ギリシャは1枚目に**白い縦長の紙**を添える。ニューヨークは1枚目の今の絵が縦長なので要らない。

#### O-1 写真から　ニューヨーク — N2 の角度で、いろいろな建物を混ぜる

<img src="https://images.pexels.com/photos/13713060/pexels-photo-13713060.jpeg?auto=compress&cs=tinysrgb&w=640" width="200" alt="N2"> <img src="../../art/grok/pack9/view-1-ny-b.jpg" width="76" alt="今のニューヨーク">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を2枚とも保存して、1枚目・2枚目の順に添える
3. プロンプトを貼って送る
4. 見るところ：エンパイア・ステートがまん中より少し左の中景にある／見下ろす角度で、屋根の上面が見える／となり合う建物が似ていない（れんが・給水塔・緑の銅屋根・教会の尖塔・ガラスの塔・屋上の庭）／空が青く明るい／色鉛筆と淡い水彩の絵柄のまま／縦長／窓・枠・文字・人が無い
5. 描けたら、共有リンクをこちらのチャットに貼る（こちらで取り込み、窓にはめて並べる）

添える絵 1枚目（今の絵。絵柄と街の土台） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-1-ny-b.jpg

添える絵 2枚目（N2。角度だけ） → https://images.pexels.com/photos/13713060/pexels-photo-13713060.jpeg?auto=compress&cs=tinysrgb&w=1280

```
I am attaching two pictures. The first is my drawing: keep its gentle colored-pencil and watercolor style, its city and its tall 9:16 frame. The second is a photo: use it only for the camera angle. Do not copy the photo.

Redraw the view with the angle of the photo: we stand at a high window of an apartment in Midtown Manhattan and look down and across the city. The Empire State Building stands in the middle distance, a little left of center, rising above everything near it. The buildings below come closer to us, so we see their roofs from above, and the streets cut deep, narrow canyons between them. Far away, the river and the far shore lie on a level horizon about a third of the way down from the top.

Make the buildings varied, so that no two neighbors look alike. Mix old red-brick buildings with ornate cornices and arched windows; wooden water towers of different sizes on many roofs; brownstone rows with small rooftop gardens and trees; a cream-painted cast-iron loft building; a white stone building with a green copper roof and a little turret; a gothic church with a pointed spire; stepped Art Deco towers with spires; a few slim modern glass towers that reflect the sky; rooftop terraces with plants and striped awnings; a small park with trees between the blocks on the right. Vary the heights, shapes and colors: red brick, honey-colored stone, cream, white, soft grey, copper green and terracotta.

Make it brighter and more open than the photo: a clear, deep blue sky with a few white clouds, and fresh morning sunlight from the left. The sun itself is outside the picture.

Draw it in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines and a fine paper grain. Bright, clear, fresh colors, full of daylight, with light, clean shadows; far things fade into a light, clean haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No sun disc, no glow, no bloom, no lens flare, no sun rays, no blur.
```

#### O-2 写真から　アラブ — A3 の角度で、公園とオアシスの未来都市

**12/13 やめた**（本人「ドバイは無しにする」）。下は残しておく。

<img src="https://images.pexels.com/photos/29763202/pexels-photo-29763202.jpeg?auto=compress&cs=tinysrgb&w=640" width="200" alt="A3">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を2枚とも保存して、1枚目・2枚目の順に添える（1枚目は白い縦長の紙。仕上がりを縦長にするため）
3. プロンプトを貼って送る
4. 見るところ：椰子の形の島が、緑の公園と池・噴水のオアシスになっている／未来の塔に緑のテラスがある／砂や土の色が少ない（砂漠は地平線の細い線だけ）／空が青く明るい／色鉛筆と淡い水彩の絵柄／縦長で、端まで絵がある（白い余白が無い）／窓・枠・文字・人が無い
5. 描けたら、共有リンクをこちらのチャットに貼る（こちらで取り込み、窓にはめて並べる）

添える絵 1枚目（白い縦長の紙。縦長にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/canvas-9x16.png

添える絵 2枚目（A3。角度と配置だけ） → https://images.pexels.com/photos/29763202/pexels-photo-29763202.jpeg?auto=compress&cs=tinysrgb&w=1280

```
A tall vertical illustration (9:16) of the view from a high floor of an ultra-luxury hotel in a dreamlike Arabian city of the future. I am attaching two pictures. The first is only a blank tall sheet that sets the tall vertical shape: paint the new illustration over the whole of it, edge to edge, with no margins and no border. Use the second, a photo, only for the camera angle and the layout. Do not copy it: make the place a bright fantasy.

We look down from very high, as in the photo. Below us, a palm-shaped island spreads its curving fronds into a calm turquoise sea. The island is a lush garden oasis: every frond is a green park with groves of palm trees, flower gardens, fountains, winding paths and shining blue lagoons, with a few small white villas half hidden among the trees. Across the water, along the coast, stand gleaming futuristic towers of glass and white metal with sculptural, twisting and sail-like shapes, with green terraces and hanging gardens on their sides and sky bridges between them. Between the towers run wide boulevards lined with palms, with parks and blue pools. Little white boats rest in a round marina. The sea stretches to a level horizon about a third of the way down from the top. Only far away, a thin, pale golden line of desert touches the horizon.

Keep sandy and earthy colors to a minimum: the ground is green gardens, white stone and blue water. Make it brighter and more open than the photo: a clear, deep blue sky with a few white clouds, sparkling water, and fresh sunlight from the left. The sun itself is outside the picture.

Draw it in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines and a fine paper grain. Bright, clear, fresh colors, full of daylight, with light, clean shadows; far things fade into a light, clean haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No sun disc, no glow, no bloom, no lens flare, no sun rays, no blur.
```

#### O-3 写真から　ハワイ — H2 の色と角度に、H1 の通りと海沿いのホテル

<img src="https://images.pexels.com/photos/4319881/pexels-photo-4319881.jpeg?auto=compress&cs=tinysrgb&w=640" width="200" alt="H2"> <img src="https://api.openverse.org/v1/images/57533da0-5adf-4568-8392-e3ad46fcb58f/thumb/" width="200" alt="H1">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を3枚とも保存して、1枚目・2枚目・3枚目の順に添える（1枚目は白い縦長の紙。仕上がりを縦長にするため）
3. プロンプトを貼って送る
4. 見るところ：左にホテルの列／椰子のある海沿いの通りと遊歩道、店の日よけ／浜にパラソル／エメラルドの海と真っ青な空／奥にダイヤモンドヘッド／椰子が等間隔に並んでいない／太陽の円が無い／色鉛筆と淡い水彩の絵柄／縦長で、端まで絵がある（白い余白が無い）／窓・枠・文字・人が無い
5. 描けたら、共有リンクをこちらのチャットに貼る（こちらで取り込み、窓にはめて並べる）

添える絵 1枚目（白い縦長の紙。縦長にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/canvas-9x16.png

添える絵 2枚目（H2。色・角度・浜） → https://images.pexels.com/photos/4319881/pexels-photo-4319881.jpeg?auto=compress&cs=tinysrgb&w=1280

添える絵 3枚目（H1。通りとホテル） → https://api.openverse.org/v1/images/57533da0-5adf-4568-8392-e3ad46fcb58f/thumb/

```
A tall vertical illustration (9:16) of the ocean view from a high floor of a resort hotel on Waikiki Beach in Honolulu. I am attaching three pictures. The first is only a blank tall sheet that sets the tall vertical shape: paint the new illustration over the whole of it, edge to edge, with no margins and no border. The second and third are photos: use the second for the colors, the camera angle and the beach, and the third for the seaside avenue and the hotels along the shore. Do not copy either photo: make it brighter and more open.

We look down and along the shore from high up. On the left, a row of tall, pale hotels with balconies curves away along the coast. In front of them runs a wide seaside avenue with a few small cars, and beside it a promenade for walking and jogging, with low shops and cafes under colorful awnings. Tall coconut palms stand along the avenue and the beach in loose groups of different heights, never in an even row. Between the promenade and the sea, a bright white-sand beach is dotted with rows of turquoise and white beach umbrellas. The water is clear emerald green near the shore over the pale reef, turning deep blue farther out, with soft lines of small white waves. A white catamaran with a yellow sail floats near the beach. At the far end of the shore, the green volcanic crater of Diamond Head rises from the sea. The ocean meets a level horizon about a third of the way down from the top.

Make it brighter and more open than the photos: a brilliant, deep blue sky with a few big white clouds, a sparkling emerald sea, and fresh sunlight from the left. The sun itself is outside the picture.

Draw it in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines and a fine paper grain. Bright, clear, fresh colors, full of daylight, with light, clean shadows; far things fade into a light, clean haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No sun disc, no glow, no bloom, no lens flare, no sun rays, no blur.
```

#### O-4 写真から　ギリシャ — G1 の船と緑、G3 の色

<img src="https://api.openverse.org/v1/images/4e9e7034-2d70-4e4c-b312-b90d363b8c6e/thumb/" width="200" alt="G1"> <img src="https://images.pexels.com/photos/15238314/pexels-photo-15238314.jpeg?auto=compress&cs=tinysrgb&w=640" width="200" alt="G3">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を3枚とも保存して、1枚目・2枚目・3枚目の順に添える（1枚目は白い縦長の紙。仕上がりを縦長にするため）
3. プロンプトを貼って送る
4. 見るところ：白い家がぎっしり並ぶ町／家の間に緑（オリーブ・糸杉・ブーゲンビリア）／風車／三本マストの帆船／絶壁が無く、ゆるい坂で海へ下りる／明るい白とターコイズの海（G3 の色）／色鉛筆と淡い水彩の絵柄／縦長で、端まで絵がある（白い余白が無い）／窓・枠・文字・人が無い
5. 描けたら、共有リンクをこちらのチャットに貼る（こちらで取り込み、窓にはめて並べる）

添える絵 1枚目（白い縦長の紙。縦長にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/canvas-9x16.png

添える絵 2枚目（G1。配置・船・緑） → https://api.openverse.org/v1/images/4e9e7034-2d70-4e4c-b312-b90d363b8c6e/thumb/

添える絵 3枚目（G3。色だけ） → https://images.pexels.com/photos/15238314/pexels-photo-15238314.jpeg?auto=compress&cs=tinysrgb&w=1280

```
A tall vertical illustration (9:16) of the view from a terrace on a hill above a Greek island town by the sea. I am attaching three pictures. The first is only a blank tall sheet that sets the tall vertical shape: paint the new illustration over the whole of it, edge to edge, with no margins and no border. The second and third are photos: use the second for the layout, the sailing ship and the green between the houses, and the third only for the colors. Do not copy either photo: make it brighter and more open.

Below us, a whole town of white cubic houses with flat roofs spreads down a gentle slope to the harbor, many houses close together, with blue doors and shutters, a few little chapels with blue or red domes, and a row of white windmills on a low ridge to one side. Green grows between the houses: olive trees, tall cypresses, a few palms and bushes of pink bougainvillea, so the white town is mixed with fresh green. No tall cliffs: the land slopes gently down to the water. In the calm bay floats a large old sailing ship with three masts, with a few small white boats. Small rocky islands lie on the sea farther out. The sea meets a level horizon a little less than halfway down from the top.

Use the colors of the third picture: bright, clean whites, clear turquoise water near the shore turning deeper blue farther out, and a light, clear blue sky with a few soft white clouds. Fresh sunlight from the left, with light blue-grey shadows on the walls. The sun itself is outside the picture.

Draw it in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines and a fine paper grain. Bright, clear, fresh colors, full of daylight, with light, clean shadows; far things fade into a light, clean haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No sun disc, no glow, no bloom, no lens flare, no sun rays, no blur.
```

### O-1 直し　ニューヨーク — 塔を数本にして、空と公園を広く

<img src="../../art/grok/pack9/view-1-ny.jpg" width="160" alt="描いた絵 O-1">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：塔が3〜4本だけで、間に空がある／空が上半分／右に公園、奥に川／白い太陽の円が無い／色鉛筆と淡い水彩の絵柄（くっきりしたアニメの塗りが残っていない）／縦長のまま／窓・枠・文字・人が無い
5. 描けたら、ここに貼る

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-1-ny.jpg

```
Edit this picture. Keep the same place and the same kind of view from high up in the middle of New York, and keep the tall 9:16 frame. Make it calmer and more natural, with far fewer buildings, and tilt the view up a little so the horizon sits near the middle of the picture and the upper half is open sky.

Keep only a few towers: the slim Art Deco tower with its stepped top and spire, and two or three other tall towers, spaced well apart with sky between them. Everything else drops far below into low, soft rows of rooftops with a few small wooden water towers, fading into the distance. On the right, the big green park opens wide, and beyond it a calm river and the far shore lie along the horizon. A few soft, rounded white clouds.

Take out the white sun disc: the sun is high above, outside the picture, and the daylight is soft and warm.

Redraw everything in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines, a fine paper grain, and soft, slightly muted colors with a warm touch and creamy highlights. Keep the whole picture light and airy with low contrast, so it stays quietly in the background; far things fade into a pale, warm haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No glow, no bloom, no lens flare, no sun rays, no blur.
```

### O-2 直し　アラブの未来都市 — 塔を4〜5本にして、砂漠と海を広く

<img src="../../art/grok/pack9/view-2-arab.jpg" width="160" alt="描いた絵 O-2">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：塔が4〜5本だけで、離れて立つ／右に砂丘、左に青緑の海／道路・橋・プールが無い／白い太陽の円が無い／色鉛筆と淡い水彩の絵柄（くっきりしたアニメの塗りが残っていない）／縦長のまま／窓・枠・文字・人が無い
5. 描けたら、ここに貼る

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-2-arab.jpg

```
Edit this picture. Keep the same place and the same kind of view from a very high floor of a luxury hotel in a desert city of the future, and keep the tall 9:16 frame. Make it calmer and more natural, with far fewer buildings, and tilt the view up a little so the horizon sits near the middle of the picture and the upper half is open sky.

Keep only four or five of the white, sail-shaped towers, spaced far apart with wide gaps of sky and sand between them. Remove the crowded blocks, the curving roads, the bridges and the pools. Open up the land: smooth golden sand dunes roll away toward the horizon on the right, and on the left lies a calm turquoise sea with a gently curving pale shoreline. Only a few palm trees and one small green garden at the foot of the towers.

Take out the white sun disc: the sun is high above, outside the picture, and the daylight is soft and warm.

Redraw everything in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines, a fine paper grain, and soft, slightly muted colors with a warm touch and creamy highlights. Keep the whole picture light and airy with low contrast, so it stays quietly in the background; far things fade into a pale, warm haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No glow, no bloom, no lens flare, no sun rays, no blur.
```

### O-3 直し　ハワイ — 建物を消して、海と空を広く

<img src="../../art/grok/pack9/view-3-hawaii.jpg" width="160" alt="描いた絵 O-3">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：建物・屋根が無い／ヤシ・白い浜・青緑の浅瀬・左の岬・白い船が残っている／空が広い／白い太陽の円が無い／色鉛筆と淡い水彩の絵柄（くっきりしたアニメの塗りが残っていない）／縦長のまま／窓・枠・文字・人が無い
5. 描けたら、ここに貼る

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-3-hawaii.jpg

```
Edit this picture. Keep the same place and the same ocean view from a high floor of a resort hotel in Hawaii, and keep the tall 9:16 frame. Make it calmer and more natural, and tilt the view up a little so the horizon sits near the middle of the picture, with more open sky.

Remove every building and roof among the trees at the bottom. Keep the curving white-sand beach, a few tall coconut palms leaning gently, the clear turquoise water over the pale reef with soft lines of small white waves, the green volcanic headland on the left, and the one small white catamaran. Let the ocean and the sky take most of the picture, with a few big, soft summer clouds.

Take out the white sun disc: the sun is high above, outside the picture, and the daylight is soft and warm.

Redraw everything in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines, a fine paper grain, and soft, slightly muted colors with a warm touch and creamy highlights. Keep the whole picture light and airy with low contrast, so it stays quietly in the background; far things fade into a pale, warm haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No glow, no bloom, no lens flare, no sun rays, no blur.
```

### O-3 直し2　ハワイ — 太陽を消す

<img src="../../art/grok/pack9/view-3-hawaii-b.jpg" width="160" alt="直したハワイ">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：左上の太陽と光の筋が無く、空と雲になっている／ほかは同じ（岬・浅瀬・浜・ヤシ・船・地平線の高さ）／色鉛筆と淡い水彩の絵柄のまま
5. 描けたら、ここに貼る

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-3-hawaii-b.jpg

```
Edit this picture. Remove the sun and its rays in the upper left, and fill that part with the same soft, pale sky and a few soft clouds. Keep everything else exactly the same: the same headland, reef, beach, palms and boat, the same horizon, the same tall 9:16 frame, and the same soft colored-pencil and watercolor style. No sun disc, no sun rays, no glow, no lens flare, no text.
```

### O-4 直し　ギリシャ — 家を数軒にして、崖と海を広く

<img src="../../art/grok/pack9/view-4-greece.jpg" width="160" alt="描いた絵 O-4">

1. 新しいチャットを開く
2. すぐ下のリンクの絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：白い家が5〜6軒と、青いドームの礼拝堂が1つだけ／その下は岩の崖とオリーブ／海が広い／白い太陽の円が無い／色鉛筆と淡い水彩の絵柄（くっきりしたアニメの塗りが残っていない）／縦長のまま／窓・枠・文字・人が無い
5. 描けたら、ここに貼る

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-4-greece.jpg

```
Edit this picture. Keep the same place and the same kind of view over a Greek island coast, and keep the tall 9:16 frame. Make it calmer and more natural, with far fewer houses, and tilt the view up a little so the horizon sits near the middle of the picture and the upper half is open sky.

Keep only a small cluster of five or six white houses with rounded corners and blue doors, and one little white chapel with a blue dome, on the cliff top at the right. Remove all the other houses and stairways: below them, the cliff becomes natural rock in warm ochre and soft grey, with a few olive trees and one bush of pink bougainvillea. The calm blue sea opens wide across the picture, with a small rocky island and one small white sailing boat.

Take out the white sun disc: the sun is high above, outside the picture, and the daylight is soft and warm.

Redraw everything in a gentle storybook style: light watercolor washes with soft colored-pencil strokes on top, thin warm brown pencil outlines, a fine paper grain, and soft, slightly muted colors with a warm touch and creamy highlights. Keep the whole picture light and airy with low contrast, so it stays quietly in the background; far things fade into a pale, warm haze. Only the scenery: no window, no window frame, no room, no glass. No people close enough to see, no animals, no text, no signs, no logos. No glow, no bloom, no lens flare, no sun rays, no blur.
```

### 描いた4案の元のプロンプト（描けた）

<details><summary>開く</summary>

#### O-1　ニューヨークの真ん中の高層アパート

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：景色だけで、窓・枠・部屋が無い／縦長／アニメの背景画の描き方（平らなポスター風になっていない）／文字・看板・人が無い
4. 描けたら、ここに貼る

```
A tall vertical illustration (9:16) of the view from a high-floor apartment right in the middle of Manhattan, New York, in the style of a Japanese TV anime background painting. Only the scenery fills the picture: no window, no window frame, no room, no glass.

We are high up among the skyscrapers. Around us, at about our height and taller, stand classic Art Deco towers with stepped tops and slender spires, mixed with tall modern glass towers that reflect the sky. Old brick buildings below have wooden water towers on their roofs. Far below, long straight avenues run away into the distance between the buildings, with tiny yellow taxis. In the distance on the right, the green of a big park opens between the towers, and beyond everything a thin line of river and the far shore sits on a level horizon a little above the middle of the picture. A clear, bright blue sky with a few clouds. The sun is high on the left.

Crisp clean linework, cel shading with clear shadow shapes, rich but natural colors, clean detail. No glow, no bloom, no lens flare, no sun rays, no blur. No text anywhere, no signs or billboards with letters, no logos, no people close enough to see, no animals.
```

#### O-2　アラブの超高級ホテルから見下ろす未来都市

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：景色だけで、窓・枠・部屋が無い／縦長／アニメの背景画の描き方（平らなポスター風になっていない）／砂漠が街の向こうに見える／文字・人が無い
4. 描けたら、ここに貼る

```
A tall vertical illustration (9:16) of the view from a high floor of an ultra-luxury hotel in an Arabian city of the future, in the style of a Japanese TV anime background painting. Only the scenery fills the picture: no window, no window frame, no room, no glass.

We look down from very high above a gleaming futuristic city: super-tall towers of glass and white metal with sculptural, twisting and sail-like shapes, sky bridges between towers, wide boulevards lined with palm trees, and turquoise pools and green gardens on rooftops far below. On one side, the city meets a calm turquoise sea with a palm-shaped island. Beyond the last towers, golden desert dunes roll away to a level horizon a little above the middle of the picture. A clear, bright sky, pale blue near the horizon. The sun is high on the left, and the light is warm and golden.

Crisp clean linework, cel shading with clear shadow shapes, rich but natural colors, clean detail. No glow, no bloom, no lens flare, no sun rays, no blur. No haze. No text anywhere, no signs, no logos, no people close enough to see, no animals.
```

#### O-3　ハワイのリゾートホテルのオーシャンビュー

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：景色だけで、窓・枠・部屋が無い／縦長／アニメの背景画の描き方（平らなポスター風になっていない）／浜・ヤシ・青緑の浅瀬・水平線がある／文字・人が無い
4. 描けたら、ここに貼る

```
A tall vertical illustration (9:16) of the ocean view from a high floor of a resort hotel in Hawaii, in the style of a Japanese TV anime background painting. Only the scenery fills the picture: no window, no window frame, no room, no glass.

Below us, a curving white-sand beach lined with tall coconut palms runs along the bottom of the picture. The water near the shore is clear turquoise over a pale reef, turning deeper blue farther out, with lines of small white waves breaking on the reef. Out on the ocean, one white catamaran with a sail. On the left, a green volcanic headland with a broad crater rim rises from the sea. The deep blue ocean stretches to a straight, level horizon a little above the middle of the picture, under a bright blue sky with big white summer clouds. The sun is high on the left.

Crisp clean linework, cel shading with clear shadow shapes, rich but natural colors, clean detail. No glow, no bloom, no lens flare, no sun rays, no blur. No text anywhere, no signs, no logos, no people close enough to see, no animals.
```

#### O-4　ギリシャの白い家が並ぶ海岸

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：景色だけで、窓・枠・部屋が無い／縦長／アニメの背景画の描き方（平らなポスター風になっていない）／白い家が崖に重なり、青いドームがある／文字・人が無い
4. 描けたら、ここに貼る

```
A tall vertical illustration (9:16) of the view from a high terrace on a Greek island coast, in the style of a Japanese TV anime background painting. Only the scenery fills the picture: no window, no window frame, no room, no glass.

White cubic houses with rounded corners cascade down a steep cliff toward the sea, stacked one above another, with small blue doors and shutters, a few round blue domes on little white chapels, narrow stairways between them, and bright bougainvillea flowers spilling over some walls. Below, the deep blue Aegean sea fills a wide bay, with one small white sailing boat and a dark rocky island in the distance. The sea stretches to a straight, level horizon a little above the middle of the picture, under a clear, bright blue sky. The sun is high on the left, so the white walls are bright, with clean blue-grey shadows on their right sides.

Crisp clean linework, cel shading with clear shadow shapes, rich but natural colors, clean detail. No glow, no bloom, no lens flare, no sun rays, no blur. No text anywhere, no signs, no logos, no people close enough to see, no animals.
```

</details>

## 2. 選んだ景色の夜

### O2　夜（写真からの3枚）— 昼の絵からこちらで作る

**12/13 変えた：夜は Grok に描かせない。** 昼の絵を夜にしてもらうと、景色ごと描き変わった（本人「昼と夜の風景変わってない？変えないようにしないといけない」）。ハワイは左のホテルが森になり、浜の弧も変わった。ギリシャは帆船が消え、町並みと岸の形が変わった。ニューヨークも建物の位置が少しずつずれた。昼と夜の線の重なりは、ニューヨーク 88%・ハワイ 79%・ギリシャ 76%（別の景色どうしでも 53% 重なる）。

夜は、昼の絵そのものから [make-night.py](../../app/tools/make-night.py) で作る。画素の位置は動かさず、光だけを変えるので、形は昼と同じになる。
- 空：夜の青のグラデーションと星。雲は昼の位置のまま暗くする
- 地上：暗く、青へ寄せる（色味は Grok の夜に合わせる）。海はさらに深い青
- 灯り：窓の一部に灯す。灯りの縁はくっきり、にじみ無し
- ハワイとギリシャ：右上に月と月の道（窓の桟を避ける）
- ニューヨーク：月は出さず、エンパイア・ステートのてっぺんを金色にする

<img src="../../art/grok/pack9/compare-daynight-window.jpg" width="320" alt="窓にはめた昼と夜（3つ）">

窓にはめた昼と夜 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/compare-daynight-window.jpg （部屋は夜の絵がまだ無いので、仮に暗くしただけ）

Grok の夜とのずれ（昼｜Grok の夜｜線の重ね｜こちらの夜｜空と海の見分け） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/compare-daynight-drift.jpg

夜の3枚：[ニューヨーク](../../art/grok/pack9/view-1-ny-night.jpg)・[ハワイ](../../art/grok/pack9/view-3-hawaii-night.jpg)・[ギリシャ](../../art/grok/pack9/view-4-greece-night.jpg)。Grok の夜（色の見本にだけ使う）：[ニューヨーク](../../art/grok/pack9/grok-night-1-ny.jpg)・[ハワイ](../../art/grok/pack9/grok-night-3-hawaii.jpg)・[ギリシャ](../../art/grok/pack9/grok-night-4-greece.jpg)。

**12/13 本人「この夜でok」。** この3枚を使う。

<details><summary>Grok で試した夜のプロンプト（12/13。景色が変わったので使わない）</summary>

昼の絵を添えて、夜にしてもらう案だった。月は、窓の桟（左から3分の1）を避けて右上に置く。ニューヨークは月を出さず、街の灯りだけにする。

#### O2-1 夜　ニューヨーク

<img src="../../art/grok/pack9/view-1-ny-d.jpg" width="150" alt="昼のニューヨーク">

1. 新しいチャットを開く
2. すぐ下のリンクの昼の絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：建物の形と場所が昼と同じ（エンパイア・ステート・給水塔・緑の銅屋根・尖塔・ガラスの塔）／窓の灯りがばらばらに点いている（全部は点いていない）／空が夜の青で、左の夕方の光が無い／色鉛筆と淡い水彩の絵柄のまま／灯りの縁がくっきり（光の輪・ぼかしが無い）／縦長
5. 描けたら、絵をこのチャットに貼る（こちらで窓にはめる）

添える絵（昼のニューヨーク） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-1-ny-d.jpg

```
Edit this picture. Make it night and keep everything else the same: the same buildings in the same places (the Empire State Building, the brick buildings with their wooden water towers and rooftop gardens, the white building with the green copper roof, the church spires, the glass tower), the same park, the same river, the same horizon, and the same soft colored-pencil and watercolor drawing style.

The sky becomes a deep, soft night blue, darker toward the top and a little lighter near the horizon, with a few small stars. The warm sunlight on the left is gone. Many windows light up as small, clean-edged rectangles of warm amber and cream, scattered unevenly: some rooms lit, some dark. The top of the Empire State Building is lit with clean bands of warm white light. The rooftop gardens have small strings of warm lights under the striped awnings. Deep between the buildings, the streets show thin lines of warm street lights. The river is dark blue with a few short, clean reflections of light. The park is a dark, soft green.

Every light has a clean, crisp edge: no glow, no bloom, no halo, no lens flare, no light rays, no blur. Only the scenery: no window, no window frame, no room. No people close enough to see, no animals, no text, no signs, no logos.
```

#### O2-3 夜　ハワイ

<img src="../../art/grok/pack9/view-3-hawaii-d.jpg" width="150" alt="昼のハワイ">

1. 新しいチャットを開く
2. すぐ下のリンクの昼の絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：ホテル・通り・椰子・浜・カタマラン・ダイヤモンドヘッドが昼と同じ／右上に縁のくっきりした満月、海に月の道／ホテルの窓と街灯が小さくくっきり／色鉛筆と淡い水彩の絵柄のまま／灯りの縁がくっきり（光の輪・ぼかしが無い）／縦長
5. 描けたら、絵をこのチャットに貼る（こちらで窓にはめる）

添える絵（昼のハワイ） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-3-hawaii-d.jpg

```
Edit this picture. Make it night and keep everything else the same: the same hotels on the left, the same seaside avenue and promenade with the shops, the same palms, the same beach, the same catamaran, the same Diamond Head, the same horizon, and the same soft colored-pencil and watercolor drawing style.

The sky becomes a deep, soft night blue, darker toward the top, with many small stars, and the clouds become soft blue-grey shapes. A large, pale-cream full moon with a clean edge sits high in the upper right of the sky, and a path of moonlight crosses the sea as clean, broken white strokes. The sea turns deep blue, with the reef near the shore a dark teal. Diamond Head becomes a dark silhouette with a few small lights at its foot. The hotel windows and balconies light up as small, clean-edged rectangles of warm amber, scattered unevenly. Along the avenue, small round street lamps make clean warm dots, and the cars show small white headlights and red taillights. The shops under the awnings are lit warm from inside. The sand is pale blue-grey in the moonlight. The catamaran has one small warm lantern.

Every light has a clean, crisp edge: no glow, no bloom, no halo, no lens flare, no light rays, no blur. Only the scenery: no window, no window frame, no room. No people close enough to see, no animals, no text, no signs, no logos.
```

#### O2-4 夜　ギリシャ

<img src="../../art/grok/pack9/view-4-greece-c.jpg" width="150" alt="昼のギリシャ">

1. 新しいチャットを開く
2. すぐ下のリンクの昼の絵を保存して、添える
3. プロンプトを貼って送る
4. 見るところ：家・ドーム・風車・帆船・島が昼と同じ／右上に縁のくっきりした満月、海に月の道／白い家が月明かりで青白く、窓と戸口が暖かい色／色鉛筆と淡い水彩の絵柄のまま／灯りの縁がくっきり（光の輪・ぼかしが無い）／縦長
5. 描けたら、絵をこのチャットに貼る（こちらで窓にはめる）

添える絵（昼のギリシャ） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/view-4-greece-c.jpg

```
Edit this picture. Make it night and keep everything else the same: the same white houses down the slope, the same blue and red domes, the same windmills, the same sailing ship and small boats, the same islands, the same trees and flowers, the same stone path, the same horizon, and the same soft colored-pencil and watercolor drawing style.

The sky becomes a deep, soft night blue, darker toward the top, with many small stars, and the clouds become soft blue-grey shapes. A large, pale-cream full moon with a clean edge sits high in the upper right of the sky, and a path of moonlight crosses the sea as clean, broken white strokes. The white houses turn a soft blue-white in the moonlight, with clear blue-grey shadows. Many small windows and doorways light up warm amber, scattered unevenly. A few small lanterns along the stone path and around the harbor make small, round, clean warm lights. The sailing ship has a few small warm lanterns on its deck and masts. The sea turns deep blue, a little lighter near the shore. The pink flowers and green trees stay, darker and calmer.

Every light has a clean, crisp edge: no glow, no bloom, no halo, no lens flare, no light rays, no blur. Only the scenery: no window, no window frame, no room. No people close enough to see, no animals, no text, no signs, no logos.
```

</details>

### O2 の前のプロンプト（直しの絵用。使わない）

「写真から」で描いた絵を選んだときは、O2 をその絵に合わせて書き直す（描けた絵を見てから書く）。下の4本は、直しの絵用。**12/13 写真からの3枚（ニューヨーク・ハワイ・ギリシャ）に決まった。夜は昼の絵からこちらで作る（上）。**

1. 選んだ案の **直しを描いたチャットで続ける**。直した絵を開いて **「編集」**
2. 選んだ案のプロンプト（O2-1〜O2-4 のどれか1つ）を貼って送る
3. 見るところ：景色の形と地平線が昼の絵と同じ／色鉛筆と淡い水彩の絵柄のまま／月・灯りの縁がくっきりしている（光の輪・ぼかしが無い）
4. 描けたら、ここに貼る

添える絵 → 直しで描いた絵のうち、選んだ1枚（そのチャットの中にある。添え直さなくてよい）

O2-1（ニューヨークを選んだとき）

```
Edit this picture. Make it night and keep everything else the same: the same few towers, the same rooftops far below, the same park and river, the same horizon and the same soft colored-pencil and watercolor drawing style. The sky becomes a deep, soft night blue, darker toward the top, with a few stars. Many of the towers' windows light up as small, clean-edged rectangles of warm amber and cream, but not all of them. The top and spire of the Art Deco tower are lit in warm white and gold. The streets far below become thin lines of tiny warm lights. The park stays dark and quiet, and the river reflects a few lights as short horizontal strokes. No halos around lights, no glow, no bloom, no blur, no lens flare, no text, no people, no animals.
```

O2-2（アラブの未来都市を選んだとき）

```
Edit this picture. Make it night and keep everything else the same: the same few towers, the same sea, the same desert, the same horizon and the same soft colored-pencil and watercolor drawing style. The sky becomes a deep, soft night blue, darker toward the top, with a thin crescent moon high on the left and a few stars. The towers light up with fine lines of warm white and gold light along their edges, and many windows become small, clean-edged rectangles of warm light. The shoreline becomes a thin line of tiny warm lights. The desert becomes a dark, cool blue under the moon, with pale moonlit edges on the dune crests, and the sea shows a few short strokes of moonlight. No halos around lights, no glow, no bloom, no blur, no lens flare, no text, no people, no animals.
```

O2-3（ハワイを選んだとき）

```
Edit this picture. Make it night and keep everything else the same: the same beach, the same palms, the same headland, the same horizon and the same soft colored-pencil and watercolor drawing style. The sky becomes a deep, soft night blue, darker toward the top, with many small stars. A large full moon in pale cream sits high on the left with a clean edge, and a path of moonlight crosses the ocean toward us as short horizontal strokes of pale cream. The palms become dark silhouettes against the sky, and a few small warm torch lights stand along the beach. The white waves on the reef stay faintly visible. No buildings. No halos around lights, no glow, no bloom, no blur, no lens flare, no text, no people, no animals.
```

O2-4（ギリシャを選んだとき）

```
Edit this picture. Make it night and keep everything else the same: the same few white houses, the same chapel, the same cliff, the same sea, the same horizon and the same soft colored-pencil and watercolor drawing style. The sky becomes a deep, soft night blue, darker toward the top, with a few stars and a large pale-cream full moon high on the left with a clean edge. The white houses turn soft blue-grey in the moonlight, and their small windows and doorways glow warm amber as clean shapes. A string of small warm lights runs along one terrace. The sea becomes dark blue, with a path of moonlight as short horizontal strokes. No halos around lights, no glow, no bloom, no blur, no lens flare, no text, no people, no animals.
```

窓の外を動かす動画は、景色と夜が決まってから次のパックで足す。

## 3. 部屋・夜

### R2　部屋・夜

**12/13 やめた：** Grok に描かせず、フレームからこちらで作る（夜の景色と同じ理由。描き直すと形が変わる）。下のプロンプトは記録として残す。

1. 新しいチャットを開き、下のフレームを添える
2. プロンプトを貼って送る
3. 見るところ：窓ガラスがマゼンタのまま／窓枠・棚・カウンターの位置がフレームと同じ（交互に見比べる）／棚の各段に琥珀色の帯が1本ずつ、固い縁で／物・植物・ランプが増えていない

添える絵 → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack9/frame-2.jpg

```
Edit this picture. Make it night inside this room and keep everything else exactly the same: the camera, the drawing style, the wall, the big window with its black frames and mullions, the walnut shelf with all of its compartments, the light wooden counter and its slatted front. Keep the window glass flat solid magenta, exactly as it is, and draw nothing in it.

Night lighting: the wall, the shelf and the counter become darker and slightly cooler. Along the window frame, and on the edges of the counter and the shelf that face the window, add a thin, crisp rim of cool pale-blue moonlight. Under each shelf board, a warm amber LED strip lights the compartment below it as one flat, hard-edged band of amber across the back panel; the rest of each compartment stays dark. The counter top stays evenly dim: one flat color with one hard-edged shadow. No glow, no bloom, no blur, no light rays. No objects, no plants, no lamps, no animals, no text.
```

## 4. 光

### B1　バスクライト・点いている

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：背景がマゼンタ一色／黒いコードが絵の上の端まで続いている／傘がテラコッタで、縁の内側に電球の面が見える／光の筋・光の輪が無い

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures.

On that magenta background, draw only one pendant lamp that is also a reptile basking lamp, hanging in the upper middle of the picture. A long, thin black fabric cord comes straight down from the top edge of the picture to a small black ceramic socket cap, which holds a wide dome shade of glossy terracotta-orange enamel (#B5523B), smooth and round like a bowl turned upside down, about one third as wide as the picture. We see it from slightly below, so a sliver of the inside of the shade shows at its rim, and the round face of the bulb shows just inside the rim. The lamp is ON: the bulb face is a flat warm yellow-white shape, and the inside of the shade is a flat bright amber. The outside of the shade has one hard-edged highlight on the left and one hard-edged shadow on the right.

Nothing else in the picture: no light beam, no light pool, no glow, no halo, no rays, no ceiling, no hook, no animals, no text. No magenta or pink anywhere on the lamp or the cord.
```

### B2　バスクライト・消えている（B1 の絵から）

**12/13 やめた：** B1 の絵からこちらで作る（電球の面と傘の内側の色だけ塗り替える）。下は記録。

1. B1 と **同じチャットで続ける**。B1 で選んだ絵を開いて **「編集」**
2. プロンプトを貼って送る
3. 見るところ：ランプの形・大きさ・位置が B1 と同じ（交互に見比べる）／電球の面が灰色がかったクリーム色／背景がマゼンタのまま

添える絵 → B1 で選んだ絵（Grok の中にある。まだリポジトリに無い）

```
Edit this picture. Turn the lamp OFF and keep everything else exactly the same: the same lamp, the same cord, the same size and position, and the same flat magenta background. The bulb face becomes a flat pale grey-cream, and the inside of the shade becomes a flat dark terracotta shadow. No glow anywhere. No other changes.
```

### S1　スポットライト・点いている

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：背景がマゼンタ一色／器具が1灯だけで、真下を向いている／下の口が白い楕円で、光の筋が無い

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures.

On that magenta background, draw only one small ceiling track spotlight, large and centered in the picture: a short black adapter block at the top, a short black stem with a round pivot joint, and a black cylindrical spotlight head pointing straight down, with a thin brass ring around its open bottom end. We see it from the front and slightly from below, so the bottom opening shows as a thin flat ellipse. The light is ON: that ellipse is a flat warm white. One hard-edged highlight runs down the left side of the cylinder.

Nothing else in the picture: no rail, no ceiling, no light beam, no light cone, no glow, no halo, no animals, no text. No magenta or pink anywhere on the spotlight.
```

### S2　スポットライト・消えている（S1 の絵から）

**12/13 やめた：** S1 の絵からこちらで作る（下の口の色だけ塗り替える）。下は記録。

1. S1 と **同じチャットで続ける**。S1 で選んだ絵を開いて **「編集」**
2. プロンプトを貼って送る
3. 見るところ：器具の形・大きさ・位置が S1 と同じ／下の口が暗い灰色／背景がマゼンタのまま

添える絵 → S1 で選んだ絵（Grok の中にある。まだリポジトリに無い）

```
Edit this picture. Turn the spotlight OFF and keep everything else exactly the same: the same spotlight, the same size and position, and the same flat magenta background. The ellipse at the bottom opening becomes a flat dark grey. No glow anywhere. No other changes.
```

## 5. 3匹の場所

### T1　とろびのステージ

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：背景がマゼンタ一色／平たいスレートが3段、上の面が広く見える／下の端が平ら／地面の影・砂・植物が無い

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures. We see it from the front and slightly from above, the way we see the top of a counter.

On that magenta background, draw only a basking stage for a bearded dragon, standing in the lower middle of the picture: three wide, flat slabs of dark charcoal slate stacked on top of each other, each one a little smaller and set a little off to one side, like a low, wide step pyramid. The top slab is broad and flat, wide enough for a lizard to lie on, and its flat top surface is clearly visible. The slate has a few crisp layered edges and chips, a slightly lighter grey on the top surfaces where the light falls from the upper left, and one hard-edged shadow on the right side of each slab. The whole stage is about two thirds as wide as the picture, and its bottom is flat.

Nothing else in the picture: no counter, no floor, no shadow on the ground, no sand, no plants, no lamp, no animals, no text. No magenta or pink anywhere on the stone.
```

### H1　かすれのシェルター

**背景だけ緑にする。** 釉薬のすみれ色がマゼンタに近いので、抜くときに混ざらないように。

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：背景が緑一色／入口が大きく、中が暗い／釉薬が墨とすみれの色（ピンクに寄っていない）／下の端が平ら

```
A single picture on a flat, solid bright green background (#00FF00), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures. We see it from the front and slightly from above, the way we see the top of a counter.

On that green background, draw only a hide for a leopard gecko, standing in the lower middle of the picture: a handmade ceramic dome, low and wide like a small round hut, with a gently flattened top. Its glaze is a deep indigo-violet, like sumi ink mixed with violet (#4A3F6B), slightly glossy, darker where it pools near the bottom, with a few pale speckles. A big arched doorway faces us, wide and tall — about half as wide as the dome — and the inside of the doorway is one deep, flat dark shadow. The dome is about two thirds as wide as the picture, and its bottom is flat. One hard-edged highlight on the upper left of the dome, one hard-edged shadow on the right.

Nothing else in the picture: no ground, no shadow on the ground, no sand, no plants, no animals, no text. No green anywhere on the hide.
```

### W1　おぼろの木

**12/13 描けた2枚（[a](../../art/grok/pack9/parts/grok-w1-tree-a.jpg)・[b](../../art/grok/pack9/parts/grok-w1-tree-b.jpg)）から、b の横枝だけを使う。** 本人「盆栽じゃなくて、部屋の奥の方から伸びてきている棒ということでいいよ」「根元なしでいいんじゃないの」。横枝を葉の手前で切り出し、切り口を画面の右の外に置く（[compose-parts.py](../../app/tools/compose-parts.py)）。a は横枝の上に、樹皮と同じ色の小さなトカゲが描かれていた（プロンプトの「a perch for a small gecko」を描いたとみる）。

<details><summary>描き直し用に書いたプロンプト（12/13。棒にしたので使わない。Grok で試していない）</summary>

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures. We see it from the front and slightly from above, the way we see the top of a counter.

On that magenta background, draw only one ordinary potted indoor tree, the kind that stands on the floor of a café, about as tall as a person, filling most of the picture's height. At the bottom, a tall, plain cylindrical planter with a matte deep teal finish (#2F6F6A), about one quarter of the tree's height, filled with dark soil. From it rises one straight, upright trunk with dark brown bark. A little above the middle of the tree's height, one thick branch, almost as thick as the trunk, grows out sideways to the LEFT and runs almost level for a good distance; its top side is fairly flat and wide. The branch is bare bark along its whole length, with nothing on it. Above it, a full, natural crown of glossy deep-green leaves fills the upper right, with a few leaves hanging down past the branch. The leaves are simple oval shapes, each with one hard-edged darker tone.

Nothing else in the picture: no ground, no shadow on the ground, no saucer, no animals, no text. No magenta or pink anywhere on the tree or the pot.
```
</details>

<details><summary>12/13 に描いた W1 のプロンプト（盆栽に見え、a は枝にトカゲ）</summary>

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures. We see it from the front and slightly from above, the way we see the top of a counter.

On that magenta background, draw only one small indoor tree in a pot, filling most of the picture's height. At the bottom, a round pot with a glossy deep teal glaze (#2F6F6A), about one fifth of the tree's height. From it rises a sculptural trunk with dark brown bark that curves gently. A little above the middle of the tree's height, one thick branch grows out sideways to the LEFT and runs almost level for a good distance, its top side fairly flat — a perch for a small gecko. Above it, a compact, rounded crown of glossy deep-green leaves sits toward the upper right, with a few leaves hanging down past the branch. The leaves are simple oval shapes, each with one hard-edged darker tone.

Nothing else in the picture: no ground, no shadow on the ground, no saucer, no animals, no text. No magenta or pink anywhere on the tree or the pot.
```
</details>

## 6. 観葉植物

### P1　日なたの鉢（窓の側・乾いた土地）

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：背景がマゼンタ一色／鉢が3つ、横に並び、互いに触れていない／鉢の底がそろっている

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures. We see it from the front and slightly from above, the way we see the top of a counter.

On that magenta background, draw three potted plants for a sunny, dry corner, standing side by side in a row with clear magenta space between them, so that they do not touch or overlap:
1) a tall columnar cactus with a few arms, in a plain terracotta pot;
2) a snake plant with upright, sword-shaped leaves banded in dark and light green with yellow edges, in a smooth white ceramic pot;
3) a low, wide aloe with thick spiky leaves, in a shallow grey concrete bowl.
The bottoms of the three pots line up at the same height, and each pot is flat at the bottom.

Nothing else in the picture: no shelf, no table, no ground, no shadow on the ground, no animals, no text. No magenta or pink anywhere on the plants or the pots.
```

### P2　日かげの鉢（棚の側・森）

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：背景がマゼンタ一色／鉢が3つ、横に並び、互いに触れていない／ポトスのつるが鉢の前に垂れている／モンステラがいちばん大きい

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures. We see it from the front and slightly from above, the way we see the top of a counter.

On that magenta background, draw three potted plants for a shady, humid corner, standing side by side in a row with clear magenta space between them, so that they do not touch or overlap:
1) a Boston fern with many arching, feathery fronds, in a round dark-green ceramic pot;
2) a pothos in a small round cream pot, with long vines of heart-shaped leaves spilling over the front of the pot and hanging down below it;
3) a monstera with four or five big, glossy, split leaves on long stems, in a tall dark charcoal pot — the biggest of the three.
The bottoms of the three pots line up at the same height, and each pot is flat at the bottom; only the pothos vines hang lower than that line. The leaves are simple shapes, each with one hard-edged darker tone.

Nothing else in the picture: no shelf, no table, no ground, no shadow on the ground, no animals, no text. No magenta or pink anywhere on the plants or the pots.
```

### P3　吊るす鉢（画面の上の縁）

1. 新しいチャットを開く（絵は添えない）
2. プロンプトを貼って送る
3. 見るところ：背景がマゼンタ一色／吊り紐が絵の上の端まで続いている／左の鉢のほうが低く、つるも長い／2つが触れていない

```
A single picture on a flat, solid magenta background (#FF00FF), edge to edge, in the style of a Japanese TV anime background painting: crisp clean outlines in a darker shade of each shape's own color, cel shading with clear hard-edged shadow shapes, natural surface textures. We see it from the front and slightly from above, the way we see the top of a counter.

On that magenta background, draw two hanging planters side by side, with clear magenta space between them so that they do not touch. Each is a round, matte cream ceramic pot held by three thin black cords that meet at a small black ring, and from the ring one black cord goes straight up to the top edge of the picture. The left planter hangs lower than the right one. Out of each pot, trailing pothos vines with heart-shaped green leaves spill over the rim and hang down well below the pot; the left planter's vines are longer. The leaves are simple shapes, each with one hard-edged darker tone.

Nothing else in the picture: no ceiling, no hook, no wall, no animals, no text. No magenta or pink anywhere on the planters or the plants.
```

## 取り込み（こちらでやる）

| 記号 | 入れる先（`Assets.xcassets/`） | すること |
|---|---|---|
| フレーム・R2 | `stage-room-day`・`stage-room-night` | frame-3（真ん中の桟を窓ガラスにした）の、窓ガラスのマゼンタを抜く |
| 写真からの3枚（ニューヨーク・ハワイ・ギリシャ）・O2 | `stage-outside-day`・`stage-outside-night` | [compose-view.py](../../app/tools/compose-view.py) で部屋の後ろに置く。置き方は C（`--fit 140,348,564,1143`：アプリで見える窓の部分に絵をまるごと収める）。色をフレームに合わせる。夜は昼の絵から [make-night.py](../../app/tools/make-night.py) で作る（形は昼と同じ） |
| B1・B2 | `part-lamp-on`・`part-lamp-off` | マゼンタを抜き、笠を黒に塗る。コードの長さと、光の当たる形はアプリで描く |
| S1・S2 | `part-spot-on`・`part-spot-off` | ヘッダーのすぐ下に3つ並べ、それぞれの子へ向ける。レールと光の形はアプリで描く |
| T1・H1・W1 | `part-stage`・`part-shelter`・`part-perch` | H1 だけ緑を抜き、×0.78 に暗くする。W1 は木 b の横枝だけ（棒）。床の影はアプリで描く |
| P1〜P3 | `part-plant-dry-1`〜`3`・`part-plant-shade-1`〜`3`・`part-plant-hang-1`〜`2` | 1枚を鉢ごとに切り分ける |

- **はめた絵は、描けたものから順にこちらで作って見せる。** 景色の4案は、4つ並べて出す
- **12/13 パーツ11枚を部屋に仮に置いた**（[compose-parts.py](../../app/tools/compose-parts.py)、昼のニューヨーク、アプリで見える範囲）。左が a（木 a・吊り鉢 a・スポット a）、右が b、下の段は木 a の横枝のアップ（小さなトカゲ）。とろびはランプの下のステージ、かすれはシェルターの入口の前、おぼろは棚の前に出した横枝の上

<img src="../../art/grok/pack9/compare-parts-room.jpg" width="420" alt="パーツを部屋に仮に置いた絵">

- **12/13 本人の指示で直した**（「部屋の奥の方から伸びてきている棒」「ライトは黒にして」「窓の間のサッシも要らない」「シェルターの色もちょっと暗めに」）。おぼろは木 b の横枝の棒の上、バスクライトの笠は黒（明るさの濃淡は残し、中の光と電球はそのまま）、シェルターは ×0.78、窓は frame-3（真ん中の桟なし）

<img src="../../art/grok/pack9/preview-parts-room-2.jpg" width="240" alt="直した2回目">

- **12/13 3匹を1.3倍にした**（本人「キャラクターを今の1.3倍にしてほしい。小さい」「台や枝、シェルターのサイズを工夫して。ライトもね」）。3匹の高さ：おぼろ・とろび 200→260、かすれ 165→215。台 380→450 幅（とろびの足が上の段に乗る）、シェルター 300→380 幅（入口はかすれの背中）、止まり木は 250→320 幅で太さも増え、おぼろの手足が全部乗る。バスクライト 150→195 幅で、とろびの頭の 95 上に下げる（頭の位置から計算）。スポット 95→115 高さ。とろびと台を右へ 30、かすれとシェルターを右へ 95 寄せ、2つの台の重なりはシェルターが手前（左：前、右：1.3倍）

<img src="../../art/grok/pack9/compare-scale-1.3.jpg" width="480" alt="3匹を1.3倍にする前と後">

- **iPhone 16 Pro（402×874pt）の幅にそろえてある。** はめた絵は、アプリと同じ式（[stage-preview.py](../../app/tools/stage-preview.py)・寄り 1.15）で、画面の上から札の手前（0〜631pt）を切ったもの。ただし基準点がアプリの今の値と違う。**パック9をアプリに入れるときは、`Stage.anchor` を (0.35, 0.73) にする。** 12/13 の (0, 0.1)（前の板のために右と下を削った値）のままだと、カウンター・シェルター・かすれが下の札に隠れる（左の赤：今の値、真ん中の青：パック9の値）

<img src="../../art/grok/pack9/compare-iphone16pro.jpg" width="420" alt="iPhone 16 Pro での見え方：今の基準点とパック9の基準点">

- **抜く道具は、[fill-frame.py](../../app/tools/fill-frame.py) のマゼンタの見分け方で作る。** 暗い影の中のマゼンタも拾えた（フレームの棚の奥で確かめた）
- **置き場所と大きさは、パーツがそろってから、はめた絵を見て決める。** 前の指摘（シェルターを大きく、かすれを左へ、おぼろを低く、ランプを高く）は、そのとき数字にする
- **景色が決まったら、[art-direction.md](art-direction.md) の「外は高層マンション」を書き換える**

## どう作ったか

このページは一度に書いた。フレームは本人が Grok で作った空の部屋で、会話に貼られた絵をログから取り出した（1008×1792）。棚の下2段の奥と窓の上の壁は [fill-frame.py](../../app/tools/fill-frame.py) で塗った（2段目の奥の木目を写し、マゼンタの濃さから影を移した）。キャラの絵（[とろび](../../art/grok/torobi.jpg)・[かすれ](../../art/grok/kasure.jpg)・[おぼろ](../../art/grok/oboro.jpg)）は、白い2匹の後ろを暗くする判断に使った。最初の版は景色を Grok に部屋へはめさせていた。本人の指示（「絵は絵で準備して君が合成するって意味」）で、絵は1枚ずつ描き、合成はこちらでやる形に直した。本人が試したのは3枚（[O-A を部屋にはめた版](../../art/grok/pack9/tried-a-in-room.jpg)・[O-B](../../art/grok/pack9/tried-b-bay.jpg)・[O-C](../../art/grok/pack9/tried-c-mountains.jpg)）。O-B・O-C は平らなポスター風で、部屋の描き方と違ったので、景色とパーツのプロンプトから「平らな塗り」の言葉を外し、アニメの背景画の言葉にした。ほかのプロンプトは、まだ Grok で試していない。前の版（2回目の昼の絵を元にした版）は、コミット daea450 に残っている。

窓の外の4案は本人が描いた。共有リンクから4枚を取り、view-1〜view-4 として置いた（[1](../../art/grok/pack9/view-1-ny.jpg)・[2](../../art/grok/pack9/view-2-arab.jpg)・[3](../../art/grok/pack9/view-3-hawaii.jpg)・[4](../../art/grok/pack9/view-4-greece.jpg)）。[compose-view.py](../../app/tools/compose-view.py) で窓にはめ、アプリで見える範囲（画面 402×874pt・ズーム1.15）を切り出して並べた。直しの4本は、3匹の絵を見て絵柄の言葉を選び、一度に書いた。夜の4本（O2）も、直した景色に合わせて一度に書き直した。この4本は Grok で試していない。

直しの4枚は本人が描いた。共有リンクに出た8枚を取り、元の4枚と一致しない4枚を新しいものとして view-n-…-b に置いた。3通りの置き方（A・B・C）は compose-view.py で作った。部屋の目の高さ（y860）は、棚の板の明るさを行ごとに測って推定した（板の裏・上の面が見える厚みから。線を引いて消失点を求めてはいない）。地平線の高さは、絵の行ごとの青みの変わり目から測った（ハワイだけ、右側の海で測り直した）。

「写真から」の4本は、本人が選んだ写真（[view-references.md](view-references.md)）と本人の言葉から、1本ずつ書いた。写真の中身は縮小（幅600〜640）を見て書いた。絵柄の段落は4本とも同じ文で、明るく開放的にするため「少しくすんだ暖かい色」「低いコントラスト」を外した。Grok に通してはいない。12/13、写真がどれも横長と分かり、アラブ・ハワイ・ギリシャの1枚目に白い縦長の紙を足した（紙は 1008×1792 の白一色、こちらで作った）。API で描く道具（app/tools/grok-draw.py）も作ったが、API は Grok の契約と別払いなので、手で描く。O2 の3本（12/13）は、選んだ3枚の昼の絵を見て1本ずつ書いた。本人が Grok で描くと景色が変わったので、夜は make-night.py で昼の絵から作った。色味は Grok の夜の平均と散らばりに合わせ、窓の灯り・星・月の模様は乱数の種 7 で決めた。灯りがヤシや浜に付いたので、ハワイはホテルの並びだけに絞った（窓にはめた絵と拡大を見て、3回直した）。昼と夜の線の重なりは、明るさの順位で揃えた絵の輪郭（上位12%）が、3画素以内で重なる割合で測った。

パーツの11枚（12/13）は本人が描いた。共有リンクから取り、art/grok/pack9/parts/ に記号の名前で置いた。[compose-parts.py](../../app/tools/compose-parts.py) で背景を抜き、部屋に仮に置いた。置き場所は、3匹それぞれの後ろが何になるかを見て2回動かした（数字は仮）。抜いた縁は2倍に拡大して見た（ステージ・シェルター・枝）。木 a の枝のトカゲは、この拡大で見つけた。W1 の描き直しは、盆栽に見える言葉（sculptural・curves gently・small・丸い艶の鉢）と gecko を外して一度に書いた。Grok で試していない。同じ日の直し（棒・黒い笠・暗いシェルター・桟なし）は、本人の言葉どおりにこちらのコードで塗った（compose-parts.py・open-sash.py）。笠は赤橙の色相（0〜26°と345°〜）だけを黒に替え、明るさの順は残した。桟は、左右（x262・x324）が両方マゼンタの行だけを塗った（963行）。2倍の拡大で、桟の跡・笠の縁・棒の上のおぼろの足を見た。iPhone 16 Pro の見え方は、パーツを置いた板（切る前）を stage-preview.py に通して作った。はめた絵の切り方（140,192,837,1285）は、寄り 1.15・基準点 (0.346, 0.731) の画面の 0〜631pt と一致した（x 0.139〜0.829・y 0.107〜0.717）。

3匹の1.3倍（12/13）は、本人の言葉どおりに高さを ×1.3 し、台・シェルター・枝・ライトの大きさと位置は、3匹の幅（アクターの絵の縦横比：おぼろ・とろび 1.02、かすれ 1.14）とアプリで見える幅（x140〜837）から一度に決めた。バスクライトの高さだけは、とろびの頭の位置から計算している。はめた絵を1回見て、直さずに確定した（2倍の拡大では見ていない）。切り方は前と同じなので、iPhone 16 Pro で見える範囲はこの絵と一致する（stage-preview.py には通し直していない）。前と後の比較（compare-scale-1.3.jpg）は、2枚を横に並べただけの使い捨てのコードで作った（コードは残していない）。
