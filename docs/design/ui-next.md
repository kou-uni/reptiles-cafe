# アプリの次の形（2026-12-12 案）

開いた瞬間に「おっ」となり、手数が1つでも減るものだけを足す。機能の棚卸しにしない。

## 誰が、いつ開くか

- **朝のひと目**: みんな元気か。温度とキャラの顔で一瞬でわかればいい
- **夜にそっと見る**: 照明をつけて、カメラで様子を見る（済み）
- **記録したいとき**: うんち・ごはん。いまはチャットで伝えていて、手数が多い
- **留守のあいだ（正月）**: 家は大丈夫か。温度・エアコン・カメラを1画面で

## やる3つ（この順）

1. **キャラを絵にする。** 今の図形のキャラ（`Design/Critter.swift`、気分は comfy / sleepy / cold / hot / unknown）を、
   Grok の絵に差し替える。気分の決め方は今のまま（実際の温度から）。絵が無い気分は今の図形に戻す
2. **1匹ずつのページで、ワンタップ記録。** `AnimalSheet` に「うんち（ふつう／ゆるい）」「ごはん」。
   「ふつうが N 回続いた」でお祝いの絵を出す。記録の置き場（Mac の log/*.csv か、別か）は作る前に決める
3. **留守番モード。** 開いたら一言で「家は大丈夫」。最後の温度・エアコンの状態・カメラを1画面に

## Grok の絵（本人が作る → 共有リンクを貼る → 取り込む）

- 背景は無地の白で頼む。取り込むときに Mac の Vision で切り抜く
- 1匹につき「気分の一覧」を1枚で作る（同じ絵柄のまま5つ並ぶので、ぶれにくい）
- 置き場: `Resources/Assets.xcassets` に `critter-<種>-<気分>`、背景は `scene-<時間帯>`

## 名前の気配（2026-12-12 本人の名づけ）

色だけでなく、名前のもとになった気配をアプリ全体の芯にする。昼は和紙と墨、夜は墨の夜。

| 子 | 名前の由来 | 絵で外せないもの | アプリでの出し方 |
|---|---|---|---|
| とろび | とろ火。赤いが、鮮やかすぎない | くすんだ赤、背中に散る青（炎の根元の青） | 判子「火」、ゆっくり明滅する熾火と、青の混ざる火の粉 |
| かすれ | 墨汁のかすれ | 白い体に、筆がかすれたような墨の斑、ほぼ黒の目 | 判子「墨」、一筆の円（円相）がゆっくり息をする |
| おぼろ | ホワイトリリー（白）。模様がおぼろげ | 白が基調、溶けるようにぼやけた模様 | 判子「朧」、朧月と、前を流れるもや |

実装: `app/Sources/Design/Essence.swift`（気配・判子・壁・開いた瞬間の判子3つ）。
ぼかし・光・動きはこの気配にだけ使い、画面の面は平らなまま。

### Grok のプロンプト（共通の画風を先頭に付ける）

```
Style: cool yet cute character art, sumi-e ink painting meets kawaii mascot, soft rounded chibi body, washi paper off-white background, muted restrained palette, subtle dry-brush texture, no text, no logo
```

```
とろび: a juvenile bearded dragon, muted smoky red body like the embers of a low simmering flame (torobi), dusty-blue flecks scattered across the back like the blue base of a flame, beige head, small soft spikes and a spiky beard, not vivid, a few gentle glowing embers drifting upward
```

```
かすれ: a leopard gecko, snow-white body with a faint lavender tint, spots like dry-brush sumi ink strokes that fade at their edges (kasure), large pure jet-black glossy eyes, white belly, pink toes, a single faded ink brush circle (enso) behind it
```

```
おぼろ: a Lilly White crested gecko, pure white like a white lily, faint hazy cream-taupe markings blurring into the white like a hazy moon (oboro), pale lemon eyelash crests, soft drifting mist, a pale full moon behind thin mist
```

3匹を1枚に（キービジュアル）と、アイコン:

```
Key visual: the three together on a washi paper wall at night: the red ember dragon on the left with drifting embers, the white ink-spotted gecko in the middle in front of a faded ink circle, the white lily gecko on the right under a hazy moon, three small blank hanko seals in red, ink-black and pale taupe in the corner, calm, cool, cute
App icon: one rounded square, washi off-white, the three tiny geckos peeking from a single cream teacup, ink-wash steam, muted palette, centered, no text
```

写真から絵を起こす（Grok に写真を渡す）なら、**位置情報を外してから渡す**。2026-12-12 の写真は16枚とも位置情報つき。
iPhone の共有シートの「オプション」で位置情報を切るか、スクリーンショットを渡す

## 守ること

- 録画・録音はしない（カメラは見ている間だけ）
- 公開リポジトリ。住所・外出の時間帯・個人名を置かない
