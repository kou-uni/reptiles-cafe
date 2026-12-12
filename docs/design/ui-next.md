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

キャラの色は 2026-12-12 の写真に合わせた（[animals/](../../animals/) の「見た目」）。

- とろび: `a baby bearded dragon, reddish-orange body with dark brown bands across the back, beige head, small spikes on the sides of the head and a spiky beard`
- かすれ: `a leopard gecko, pale lavender-white body densely covered with small dark brown spots including the tail, white belly, pink toes`
- おぼろ: `a crested gecko, wide cream-colored back, brown patterned flanks and legs, pale yellow eyelash-like crests above the eyes`

写真から絵を起こす（Grok に写真を渡す）なら、**位置情報を外してから渡す**。2026-12-12 の写真は16枚とも位置情報つき。
iPhone の共有シートの「オプション」で位置情報を切るか、スクリーンショットを渡す

## 守ること

- 録画・録音はしない（カメラは見ている間だけ）
- 公開リポジトリ。住所・外出の時間帯・個人名を置かない
