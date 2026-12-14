# Grok パック10 — ロゴ（3匹が顔を出す）

> 「ロゴもデザインして欲しい。3匹が顔出してる感じがいいかな。しっかりデザインして。grokのプロンプトを出して」（2026-12-14）

## 考え方

- **ロゴは「図」と「字」に分ける。** Grok が描くのは図（3匹と、3匹が顔を出す物）だけ。字（爬虫類カフェ／REPTILES CAFE）は、アプリと同じ M PLUS Rounded 1c の Black で、こちらが組む。Grok は字が崩れやすく、日本語は特に崩れるため
- **図は、小さくしても3匹に見えること。** 頭を大きく、3つの頭の間にすき間を空け、余計な物を描かない。アプリのアイコン（29pt）まで縮めて確かめる
- **3匹の並びは、舞台と同じ。** 左にとろび（フトアゴ）、真ん中にかすれ（レオパ）、右におぼろ（クレス）。真ん中のかすれを少し高くして、3つの頭で山の形を作る
- **3案を描き、並べて1つ選ぶ。** 使う場所が違う。L1 は横長（アプリの見出し・ページの上）、L2 と L3 は正方形（アイコン・ステッカー・SNS）
- **背景はマゼンタ。** こちらで抜く。かすれ・おぼろは白いので、白い背景だと抜けない

| 記号 | 3匹が顔を出す物 | 形 | 向く使い道 |
|---|---|---|---|
| L1 | カフェの看板（字はこちらで入れる） | 横長 2:1 | 見出し・ページの上・名刺 |
| L2 | カフェのカップ | 正方形 | アイコン・ステッカー |
| L3 | まるい窓（窓の外の景色を選べるのと、つながる） | 正方形 | アイコン・バッジ |

**使い方。** まず本命の W1・W2 を描く。どれも新しいチャットで1つずつ作る。添える絵は2枚：1枚目が3匹の見本、2枚目が形を決める白い紙。直リンクはプロンプトのすぐ上にある。何枚か出たら、いちばん良い1枚をここに貼る。

<img src="../../art/grok/pack10/ref-trio.png" width="480" alt="3匹の見本">

## 本命：窓の中から、3匹が手を振って呼んでいる（12/14 本人の指示）

> 「三匹が窓の外に向かって笑顔で手を振って呼んでいる感じがいい」

**見る人は窓の外にいる。** 店の前を通りかかった人に、窓の中の3匹が「おいでよ」と手を振る。アプリを開くたびに、3匹のほうから迎えてくれる形にする。3匹とも片方の前足を高く上げて振り、もう片方の前足は窓の下の縁に置く。口を開けて笑い、こちらを見る。手を上げる高さをそろえず、3本の手が頭の間で重ならないようにする（小さくしたとき、手と頭が1つの塊に見えないように）。窓の中は、店の明かりの色（暖かいクリーム）一色にして、3匹を浮かせる。**窓は比喩で、絵の四辺がそのまま窓枠になる**（12/14 本人「枠いっぱいに窓枠があるような形に」）。

| 記号 | 窓 | 形 | 向く使い道 |
|---|---|---|---|
| W1 | 絵の四辺が窓枠 | 正方形 | アイコン・バッジ・ステッカー |
| W2 | 絵の四辺が窓枠（下の窓の台に字をこちらで入れる） | 横長 2:1 | 見出し・ページの上・名刺 |

### W1　枠いっぱいの窓から手を振る — 正方形

**窓は比喩。** 絵の四辺がそのまま窓枠になり、見る人は窓の外から中をのぞく。窓枠の内側いっぱいに3匹がいて、こちらへ手を振る。アイコンは iPhone で角が丸く切られるので、窓枠の角も丸くし、角に大事な物を置かない。

1. 新しいチャットを開く
2. すぐ下のリンクの絵を2枚とも保存して、添える（1枚目が3匹、2枚目が白い正方形の紙）
3. プロンプトを貼って送る
4. 見るところ：絵の四辺がぜんぶ木の窓枠で、外側に何も無い（マゼンタも白も無い）／下の辺は少し太い窓の台／3匹とも見本の顔のまま／3匹とも片方の前足を上げて振り、口を開けて笑い、こちらを見ている／上げた手が頭に重なっていない／窓の中は暖かいクリーム一色（家具・景色を描いていない）／字が1つも無い／正方形
5. 描けたら、ここに貼る

添える絵 1枚目（3匹の見本） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/ref-trio.png

添える絵 2枚目（白い正方形の紙。正方形にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/canvas-1x1.png

```
A logo illustration that fills the whole picture, edge to edge. Use the second picture only for the shape of the frame: make the picture a perfect square, like the second picture.

Draw the three reptile characters from the first picture, keeping their faces, colors and markings exactly, and in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, and one small hard white highlight in each big round eye.

The edges of the picture are a window frame. We stand outside a cafe and look in through its window, and the window fills the whole picture: a thick frame of honey-colored wood with a dark walnut-brown outer edge (#4A2E1F) runs along all four edges of the picture, with softly rounded inner corners. The bottom side of the frame is a little thicker: a flat wooden window sill. There is nothing outside the frame. The window is open, with no glass and no reflections. Inside the frame, the cafe is filled with one flat, warm, glowing cream color (#FFE9C2): no furniture, no lamps, no shelves, no details at all.

The three are inside the cafe, filling the window, seen from the chest up, side by side and close together, leaning toward us. They are calling to someone passing by outside: each one rests one front foot on the window sill and raises the other front foot high, waving at us with the little toes spread wide, mouths open in big happy smiles, eyes looking straight at us.
- On the left: the orange bearded dragon, with its spiky cream beard and small blue-grey spots, waving its left front foot high beside its head.
- In the middle, a little higher than the other two: the white leopard gecko with bold round black spots and huge glossy black eyes, waving one front foot just above its head.
- On the right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes, waving its right front foot high beside its head.
The three raised feet are at different heights and never cover a face or another head. The heads are large, with a clear gap between each head, so the three faces and the three waving feet read clearly even when the picture is tiny, like a phone app icon. Keep the corners of the picture free of faces and feet.

Only the window frame and the three characters. No plants, no curtains, no sign, no text, no letters, no numbers, no logos anywhere in the picture. No glow, no gradients, no blur.
```

### W2　枠いっぱいの窓から手を振る — 横長

W1 と同じ窓を横長にする。下の窓の台を太い板にして、そこに字（爬虫類カフェ）をこちらで入れる。

1. 新しいチャットを開く
2. すぐ下のリンクの絵を2枚とも保存して、添える（1枚目が3匹、2枚目が白い横長の紙）
3. プロンプトを貼って送る
4. 見るところ：W1 と同じ／下の窓の台が太い板で、何も書いていないクリーム色の面がある／横長
5. 描けたら、ここに貼る

添える絵 1枚目（3匹の見本） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/ref-trio.png

添える絵 2枚目（白い横長の紙。横長にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/canvas-2x1.png

```
A logo illustration that fills the whole picture, edge to edge. Use the second picture only for the shape of the frame: make the picture wide, twice as wide as it is tall, like the second picture.

Draw the three reptile characters from the first picture, keeping their faces, colors and markings exactly, and in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, and one small hard white highlight in each big round eye.

The edges of the picture are a window frame. We stand outside a cafe and look in through its window, and the window fills the whole picture: a thick frame of honey-colored wood with a dark walnut-brown outer edge (#4A2E1F) runs along all four edges of the picture, with softly rounded inner corners. The bottom side of the frame is a wide, flat wooden window sill, about one quarter as tall as the picture, and on its front face is a long, completely blank, flat cream panel (#FFF6E6) with a thin darker-brown rim: no letters, no marks, no pattern on it. There is nothing outside the frame. The window is open, with no glass and no reflections. Inside the frame, the cafe is filled with one flat, warm, glowing cream color (#FFE9C2): no furniture, no lamps, no shelves, no details at all.

The three are inside the cafe, in the middle of the window, seen from the chest up, side by side and close together, leaning toward us. They are calling to someone passing by outside: each one rests one front foot on the window sill and raises the other front foot high, waving at us with the little toes spread wide, mouths open in big happy smiles, eyes looking straight at us.
- On the left: the orange bearded dragon, with its spiky cream beard and small blue-grey spots, waving its left front foot high beside its head.
- In the middle, a little higher than the other two: the white leopard gecko with bold round black spots and huge glossy black eyes, waving one front foot just above its head.
- On the right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes, waving its right front foot high beside its head.
The three raised feet are at different heights and never cover a face or another head. The heads are large, with a clear gap between each head.

Only the window frame and the three characters. No plants, no curtains, no awning, no sign above, no text, no letters, no numbers, no logos anywhere in the picture. No glow, no gradients, no blur.
```

---


### W7　枠を外し、背景を抜ける色に（W6 の続き・同じチャットで）（12/14）

W6（got-w6-1.png）でほぼ決まり。本人「クレスをもっと大きく／木のフレームは無し／背景を切り抜けるように」。構図を保つため**新しいチャットにせず、W6 を描いたチャットで続けて送る**。

```
Edit this picture. Keep the three characters, their faces, poses, colors, outlines and drawing style exactly as they are, with these three changes only:

1. Remove the wooden window frame completely.
2. Replace the whole background with one flat, solid, pure green (#00FF00), edge to edge, with no shadows, no texture, no gradient and no cream color left anywhere. Keep every dark-brown outline closed so each character can be cut out cleanly. Nothing in the characters is green.
3. Make the crested gecko at the top right much bigger: its head as big as the leopard gecko's head, still climbing head-down from the top edge of the picture, waving one front foot, smiling at us.

The three together still fill the square, with only small gaps of green between them and around them. No character touches or is cut off by the edge of the picture except the crested gecko's tail at the top. No text, no letters, no logos.
```

---

### W6　3匹それぞれ違う格好で（12/14）

W5（got-w5-1.png）で埋まったが、3匹が同じ立ち姿。本人「バラエティ豊かに。クレスが上から顔出してるとか」。種の暮らしに合わせる：とろびは立つ、おぼろは上の枠から逆さに顔を出す、かすれは下で腹ばい。添えるのは ref-trio.png と canvas-1x1.png。

```
A square app-icon illustration, filled edge to edge with no empty space. Use the second picture only for the square shape.

Draw the three reptile characters from the first picture, keeping their faces, colors and markings exactly, in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, one small hard white highlight in each big round eye.

A thin frame of honey-colored wood with a dark walnut-brown outer edge (#4A2E1F) runs along all four edges of the picture: an open cafe window. Behind them, one flat warm cream color (#FFE9C2).

The three fill the window together, each in a different pose that suits its kind, all smiling with mouths wide open and looking straight at us:
- The orange bearded dragon, with its spiky cream beard and small blue-grey spots, stands tall on its hind legs along the whole left side of the window, from the bottom of the frame almost to the top, waving one front foot high above its head.
- The pale cream crested gecko, with golden spiky eyelash crests above its brown eyes, clings with its sticky toes to the top of the frame on the right and peeks down into the window from above, upside down: its head hangs down into the top-right part of the window, one front foot waves at us, and its tail curls over the top of the frame.
- The white leopard gecko, with bold round black spots and huge glossy black eyes, lies on its belly on the bottom of the frame on the right, chin up, waving one small front foot, its fat spotted tail curled beside it.
Their heads are big and close together, so the three faces form a loose triangle in the middle of the picture. The cream background shows only in small gaps. No foot covers a face. Each character has exactly two front feet and two hind feet, all attached to its body.

No text, no letters, no logos, no plants, no sign, no magenta. No glow, no gradients, no blur.
```

---

### W5　全身で窓を埋める（12/14）

W4 も上の3分の1が空いた（got-w4-1.png）。胸から上だと Grok は窓の台に寄せて描くので、**全身で立たせ、振る手を上の枠にかぶせる**。添えるのは ref-trio.png と canvas-1x1.png。

```
A square app-icon illustration, filled edge to edge with no empty space. Use the second picture only for the square shape.

Draw the three reptile characters from the first picture, in the same left-to-right order, keeping their faces, colors and markings exactly, in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, one small hard white highlight in each big round eye.

A thin frame of honey-colored wood with a dark walnut-brown outer edge (#4A2E1F) runs along all four edges of the picture: an open cafe window. Behind them, one flat warm cream color (#FFE9C2).

Show their whole bodies. The three stand up tall on their hind legs on the bottom of the frame, pressed side by side, and together they fill the whole window from the bottom of the frame to the top of the frame and from the left side to the right side. Their big heads are in the top half of the picture: the top of the middle head touches the top of the frame. Each one waves one front foot high, and that foot reaches over the top of the frame, overlapping the wood. The other front foot is pressed against its chest. Their hind feet stand on the bottom of the frame, and their tails curl around their feet. Mouths open in big happy smiles, eyes looking straight at us.
- Left: the orange bearded dragon with its spiky cream beard and small blue-grey spots.
- Middle, the tallest: the white leopard gecko with bold round black spots and huge glossy black eyes.
- Right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes.
The cream background shows only in small gaps between them. No waving foot covers a face. Each character has exactly two front feet and two hind feet.

No text, no letters, no logos, no plants, no sign, no magenta. No glow, no gradients, no blur.
```

---

### W4　余白なし。3匹で絵を埋めきる — 正方形（12/14 本命）

W3 は崩れなくなったが、**3匹が小さい**：上の3分の1が空のクリーム、下の4分の1が空の板。アイコンの大きさにすると顔が見えない（本人「上側とかもったいない」）。**配置図を添えて、3匹の頭と体で絵を埋めさせる。** 窓の台は細い帯にし、字はこちらで別に置く（ロゴの字は絵の外に組む）。

描けた W3（比べる用。Grok には添えない） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/got-w3-1.png

1. **新しいチャットを開く**
2. すぐ下のリンクの絵を2枚とも保存して、添える（1枚目が3匹、2枚目が配置図）
3. プロンプトを貼って送る
4. 見るところ：配置図の灰色の丸の場所に3匹の頭がある（上のすき間がほとんど無い）／振る手が上の窓枠のすぐ下まで届いている／窓の台は下の細い帯だけ／灰色の丸・棒が絵に残っていない／左から とろび・かすれ・おぼろ／首・肩・前足2本がつながっている／字が無い／正方形
5. 描けたら、ここに貼る。小さかったら、新しいチャットでもう一度送る

添える絵 1枚目（3匹の見本） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/ref-trio.png

添える絵 2枚目（配置図。灰色が3匹の頭・体・腕、薄い丸が手） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/layout-w4.png

```
A square app-icon illustration with no empty space. The second picture is a layout map: copy its square shape, its thin wooden window frame, its thin window sill at the bottom, and exactly where its grey shapes are. The three big grey circles are where the three heads go, the grey blocks are their bodies, the grey bars are their raised arms, and the light circles are their feet. Do not draw any grey shapes; draw the characters in their places, just as big as the grey shapes.

Draw the three reptile characters from the first picture, in the same left-to-right order as in the first picture, keeping their faces, colors and markings exactly, and in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, and one small hard white highlight in each big round eye.

The picture is an extreme close-up through a cafe window. A thin frame of honey-colored wood with a dark walnut-brown outer edge (#4A2E1F) runs along all four edges, with softly rounded corners, and at the very bottom is a thin wooden window sill, only about one tenth of the picture tall. Nothing is outside the frame. The window is open, with no glass. Behind the characters the cafe is one flat warm cream color (#FFE9C2), and only small bits of it show between them.

The three characters fill the window completely. Their heads are huge: the three heads together reach from the left side of the frame to the right side of the frame, and the middle head almost touches the top of the frame. There is almost no space above the heads: the three raised waving feet reach up to just below the top of the frame. Each character is seen from the chest up, with head, neck, shoulders and two front legs joined to one body; the body goes down behind the sill. Each one rests one front foot on the sill and waves the other front foot high, toes spread wide, mouth open in a big happy smile, eyes looking straight at us.
- On the left: the orange bearded dragon with its spiky cream beard and small blue-grey spots, waving its left front foot in the top-left corner.
- In the middle, the highest: the white leopard gecko with bold round black spots and huge glossy black eyes, waving one front foot at the top.
- On the right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes, waving its right front foot in the top-right corner.
Nothing is cut off by the frame, and no waving foot covers a face.

Only the window frame and the three characters. No empty sign or panel, no grey shapes, no magenta, no plants, no text, no letters, no numbers, no logos. No glow, no gradients, no blur.
```

---

### W3　枠いっぱいの窓から手を振る — 正方形・大きく（12/14 作り直し）

W1 で描けた3枚のうち、最後の1枚（3匹の顔が大きく、絵いっぱいに埋まっている）がいちばん近かった。ただ崩れていた：首から下が無く顔だけ浮いている／とろびが絵の端で切れている／並びが入れ替わっている／窓枠が無い／背景が赤紫。**大きさはそのままに、体をつなげ、窓枠と窓の台を戻す。** 前の絵は添えずに、見本の絵から描き直す。

描けた3枚（比べる用。Grok には添えない）
- https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/got-w1-1.jpg
- https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/got-w1-2.jpg
- https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/got-w1-3.jpg

1. **新しいチャットを開く**（前のチャットの続きで頼むと、前の絵に引っぱられる）
2. すぐ下のリンクの絵を2枚とも保存して、添える（1枚目が3匹、2枚目が白い正方形の紙）
3. プロンプトを貼って送る
4. 見るところ：絵の四辺がぜんぶ木の窓枠で、外側に何も無い（赤紫も白も無い）／3匹の頭が大きく、窓の中が左右いっぱいに埋まっている／左から とろび・かすれ・おぼろ の順／3匹とも首・肩・前足2本がつながっていて、片手は窓の台、片手は上で振っている／絵の端で切れている子がいない／振る手が顔に重なっていない／字が1つも無い／正方形
5. 描けたら、ここに貼る。崩れていたら、同じチャットで直させず、新しいチャットでもう一度送る

添える絵 1枚目（3匹の見本） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/ref-trio.png

添える絵 2枚目（白い正方形の紙。正方形にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/canvas-1x1.png

```
A square logo illustration that fills the whole picture, edge to edge. Use the second picture only for the shape: make the picture a perfect square, like the second picture.

Draw the three reptile characters from the first picture, in the same left-to-right order as in the first picture, keeping their faces, colors and markings exactly, and in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, and one small hard white highlight in each big round eye.

The edges of the picture are a window frame. We stand outside a cafe and look in through its window, and the window fills the whole picture: a frame of honey-colored wood with a dark walnut-brown outer edge (#4A2E1F) runs along all four edges of the picture, about one fourteenth of the picture wide, with softly rounded inner corners. The bottom side of the frame is thicker: a flat wooden window sill, about one sixth of the picture tall. There is nothing outside the frame. The window is open, with no glass and no reflections. Inside the frame, the cafe is one flat, warm, glowing cream color (#FFE9C2), with no furniture and no details at all.

The three are very close to the window, so close that together they fill the window from the left side of the frame to the right side of the frame. Their heads are big: each head is almost one third of the picture wide, and the three heads take up most of the picture. Each one is a whole character seen from the chest up: head, neck, shoulders and two front legs, all joined to one body, and the body continues down behind the window sill. Each one rests one front foot flat on the window sill and raises the other front foot beside its head, waving at us with the little toes spread wide, mouth open in a big happy smile, eyes looking straight at us. Each character has exactly two front feet.
- On the left: the orange bearded dragon, with its spiky cream beard and small blue-grey spots, waving its left front foot.
- In the middle, a little higher than the other two: the white leopard gecko with bold round black spots and huge glossy black eyes, waving one front foot.
- On the right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes, waving its right front foot.
The three stand shoulder to shoulder. Every head, body and waving foot stays completely inside the window frame: nothing is cut off by the edge of the picture, and no waving foot covers a face. Keep the four corners of the picture free of faces.

Only the window frame and the three characters. No magenta, no pink, no plants, no curtains, no sign, no text, no letters, no numbers, no logos anywhere in the picture. No glow, no gradients, no blur.
```

---

## はじめの3案（顔を出すだけ。本命が描けなかったときの控え）

### L1　看板のうえから — 横長

1. 新しいチャットを開く
2. すぐ下のリンクの絵を2枚とも保存して、添える（1枚目が3匹、2枚目が白い横長の紙）
3. プロンプトを貼って送る
4. 見るところ：3匹とも見本の顔のまま（とろびはオレンジで口を開けて笑う、かすれは白に黒い丸の模様で目が大きい、おぼろはクリーム色で目の上に金色のとげのまつげ）／見えるのは頭と首と前足だけ／前足の指が看板の上の縁にかかっている／看板のまん中は何も書いていないクリーム色／字が1つも無い／背景はマゼンタ一色／横長
5. 描けたら、ここに貼る

添える絵 1枚目（3匹の見本） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/ref-trio.png

添える絵 2枚目（白い横長の紙。横長にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/canvas-2x1.png

```
A logo illustration on a flat, solid magenta background (#FF00FF), edge to edge. Use the second picture only for the shape of the frame: make the picture wide, twice as wide as it is tall, like the second picture.

Draw the three reptile characters from the first picture, keeping their faces, colors and markings exactly, and in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, and one small hard white highlight in each big round eye.

In the middle of the picture stands one wide, plain wooden cafe sign board, a long rounded rectangle about four fifths as wide as the picture and a little more than one third as tall, seen straight from the front, sitting in the lower half of the picture. It is made of warm honey-colored wood with a thick darker-brown rim, and inside the rim is a large, completely blank, flat cream panel (#FFF6E6). Leave the panel empty: no letters, no marks, no pattern, no wood grain on it.

Three heads peek up from behind the top edge of the board, side by side and close together, like children peeking over a counter. Only their heads, necks and front feet show; their bodies are hidden behind the board. Each one rests both little front feet on the top edge of the board, with the toes curled over the rim.
- On the left: the orange bearded dragon, with its spiky cream beard and small blue-grey spots, mouth open in a big happy grin.
- In the middle, a little higher than the other two: the white leopard gecko with bold round black spots and huge glossy black eyes, smiling gently.
- On the right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes, smiling softly.
All three look straight at us. The heads are large, and there is a clear gap of magenta between each head, so that the three outlines read clearly even when the logo is printed very small.

Only the board and the three characters. No other objects, no cups, no plants, no ground, no shadow on the background, no text, no letters, no numbers, no logos anywhere in the picture. No glow, no gradients, no blur, no texture in the background.
```

---

### L2　カップのふちから — 正方形

1. 新しいチャットを開く
2. すぐ下のリンクの絵を2枚とも保存して、添える（1枚目が3匹、2枚目が白い正方形の紙）
3. プロンプトを貼って送る
4. 見るところ：3匹とも見本の顔のまま／カップから頭と前足だけが出ている／カップはクリーム色に、テラコッタの太い帯／字が1つも無い／湯気・泡・飲み物の中身を描いていない／背景はマゼンタ一色／正方形
5. 描けたら、ここに貼る

添える絵 1枚目（3匹の見本） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/ref-trio.png

添える絵 2枚目（白い正方形の紙。正方形にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/canvas-1x1.png

```
A logo illustration on a flat, solid magenta background (#FF00FF), edge to edge. Use the second picture only for the shape of the frame: make the picture a perfect square, like the second picture.

Draw the three reptile characters from the first picture, keeping their faces, colors and markings exactly, and in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, and one small hard white highlight in each big round eye.

In the lower part of the picture sits one big, chunky cafe mug seen from the front and a little from above, about two thirds as wide as the picture. The mug is smooth glazed ceramic in warm cream (#FFF6E6), with one broad terracotta band (#B5523B) around its middle and a round, thick handle on the right. The band is plain: no letters, no marks, no pattern on it.

The three are sitting inside the mug, and only their heads, necks and front feet show above the rim, side by side and close together. Each one rests both little front feet on the rim, with the toes curled over it.
- On the left: the orange bearded dragon, with its spiky cream beard and small blue-grey spots, mouth open in a big happy grin.
- In the middle, a little higher than the other two: the white leopard gecko with bold round black spots and huge glossy black eyes, smiling gently.
- On the right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes, smiling softly.
All three look straight at us. The heads are large, and there is a clear gap of magenta between each head, so that the three outlines read clearly even when the logo is tiny, like a phone app icon.

Only the mug and the three characters. No steam, no foam, no drink, no saucer, no spoon, no plants, no table, no shadow on the background, no text, no letters, no numbers, no logos anywhere in the picture. No glow, no gradients, no blur, no texture in the background.
```

---

### L3　まるい窓から — 正方形

1. 新しいチャットを開く
2. すぐ下のリンクの絵を2枚とも保存して、添える（1枚目が3匹、2枚目が白い正方形の紙）
3. プロンプトを貼って送る
4. 見るところ：3匹とも見本の顔のまま／まるい窓の下の縁から、頭と前足だけが出ている／窓の中は明るい水色の空と、小さな雲2つだけ（建物・景色を描いていない）／窓の輪は濃い木の色で、まんまる／字が1つも無い／窓の外はマゼンタ一色／正方形
5. 描けたら、ここに貼る

添える絵 1枚目（3匹の見本） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/ref-trio.png

添える絵 2枚目（白い正方形の紙。正方形にするため） → https://raw.githubusercontent.com/kou-uni/reptiles-cafe/main/art/grok/pack10/canvas-1x1.png

```
A logo illustration on a flat, solid magenta background (#FF00FF), edge to edge. Use the second picture only for the shape of the frame: make the picture a perfect square, like the second picture.

Draw the three reptile characters from the first picture, keeping their faces, colors and markings exactly, and in exactly their drawing style: thick, even dark-brown outlines, flat clean colors with one hard-edged shadow tone, and one small hard white highlight in each big round eye.

In the middle of the picture is one perfectly round window, like a ship's porthole, seen straight from the front and filling most of the picture. Its frame is a thick ring of dark walnut-brown wood (#4A2E1F) with a thin light honey-colored inner rim. Inside the ring is a clear, light sky blue (#BFE3F5) with two small, soft, rounded white clouds drawn as flat shapes. Nothing else is inside the window: no buildings, no sea, no sun.

The three are just below the window, peeking up into it from its lower edge, so their heads overlap the lower part of the blue circle. Only their heads, necks and front feet show, side by side and close together. Each one rests both little front feet on the lower part of the wooden ring, with the toes curled over it.
- On the left: the orange bearded dragon, with its spiky cream beard and small blue-grey spots, mouth open in a big happy grin.
- In the middle, a little higher than the other two: the white leopard gecko with bold round black spots and huge glossy black eyes, smiling gently.
- On the right: the pale cream crested gecko with golden spiky eyelash crests above its brown eyes, smiling softly.
All three look straight at us. The heads are large, and there is a clear gap between each head, so that the three outlines read clearly even when the logo is tiny, like a phone app icon.

Only the round window and the three characters. Outside the wooden ring, nothing but the flat magenta background: no wall, no room, no plants, no shadow, no text, no letters, no numbers, no logos anywhere in the picture. No glow, no gradients, no blur, no texture in the background.
```

---

## 描けたら、こちらでやること

1. マゼンタを抜く（縁の色のにじみも落とす）
2. 字を組む：「爬虫類カフェ」を M PLUS Rounded 1c Black、焦げ茶 #2B1A12。下に小さく「REPTILES CAFE」を字間を空けて。L1 は看板のクリームの面に、L2・L3 は図の下に
3. 3通りに組む：横（図＋字）・縦（図の下に字）・図だけ（アイコン）
4. 大きさの見本を1枚にする：1024・180・60・29pt、明るい地・暗い地。29pt で3匹に見えるかを見る（[今のアイコンの見本](icon-proof.jpg) と同じ形で並べる）
5. 並べて見せる。アプリのアイコンを替えるかは、並べてから決める
