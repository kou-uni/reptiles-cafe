# キャラに愛着がわく作り：調べたことと、アプリでどう使ったか（2026-12-12）

本人の依頼「ボタンをタップしたり画面が遷移する時などもっと凝って　もっとデザインを研究して」「もっとキャラクターを前面に出して、愛着が湧くようにしてほしい」に答えるために調べた。

**作り方**：調べものはエージェント1回（Web 検索と公式ドキュメント）。そのあと、この表に従ってアプリを作った（コミット b5cdef8）。出典は各行にある。「未確認」は、本文が読めずに抜粋だけで書いたもの。

## 11の型と、アプリでの使い方

| # | 型 | 根拠 | アプリでは |
|---|---|---|---|
| 1 | **触れた瞬間に返す** | 指が触れた時点でハイライトし、確定は離したとき（[WWDC18 Designing Fluid Interfaces](https://developer.apple.com/videos/play/wwdc2018/803/)） | ボタンは押すとすぐ沈み、離すとはねる（`SquishStyle`）。1匹のページの子は、さわると跳ねてひとこと |
| 2 | **待機の仕草・気分・反応を重ねる** | Duolingo のキャラは待機中にうなずく・まばたく（[Duolingo blog](https://blog.duolingo.com/world-character-visemes)）。表情はその場で組み合わせる（[Rive](https://rive.app/blog/duolingo-s-ai-powered-video-call-brings-lily-to-life)） | 3匹はばらばらの間隔で小さく跳ねる。気分（昼夜・寒い）と反応（もぐもぐ・すっきり・しょんぼり・お祝い）は絵を差し替える。「動きを減らす」設定のときは止まる |
| 3 | **状態に合った一人称のひとこと** | Duolingo は数百の文言から選ぶ（[TechCrunch](https://techcrunch.com/?p=2145036)）。Finch は鳥から声をかける（[Engadget](https://www.engadget.com/apps/this-self-care-virtual-pet-is-helping-me-get-my-act-together-160027169.html)） | 札とページに吹き出し。性格は名前の気配から（とろび＝おっとり、かすれ＝静か、おぼろ＝ふわふわ）。しばらくすると変わる |
| 4 | **覚えるが、途切れても責めない** | Streak Freeze（[Duolingo blog](https://blog.duolingo.com/how-duolingo-streak-builds-habit)）。Finch は叱らない（Engadget） | 「ふつうのうんちが N 回 つづいてる」。途切れたら「また きょうから」 |
| 5 | **お祝いは短く、すぐ閉じられる** | 終わりを待たせない（[HIG Motion](https://developer.apple.com/design/human-interface-guidelines/motion)）。`keyframeAnimator`（[WWDC23 10157](https://developer.apple.com/videos/play/wwdc2023/10157/)） | 3・5・7・10… 回のときだけ、その子の動画と粒。さわると閉じ、16秒で自分で閉じる |
| 6 | **札からページへズームで開く** | [WWDC24 10145](https://developer.apple.com/videos/play/wwdc2024/10145/)。シートでも使える（[navigationTransition](https://developer.apple.com/documentation/swiftui/view/navigationtransition(_:))） | 札が広がって1匹のページになる（iOS 18 から。17 はふつうのシート） |
| 7 | **触覚は意味ごとに1種類、少なめに** | 原因と結果を一貫させる（[HIG Playing haptics](https://developer.apple.com/design/human-interface-guidelines/playing-haptics)、[sensoryFeedback](https://developer.apple.com/documentation/swiftui/sensoryfeedback)） | 記録＝軽く。ふつうが続いた＝success。ゆるい・食べなかった＝やわらかく（失敗に感じさせないよう error は使わない） |
| 8 | **動きはバネで、割り込める** | bounce 0 が基本、0.4 を超えると大げさ（[WWDC23 Animate with springs](https://developer.apple.com/videos/play/wwdc2023/10158/)） | 画面の部品は bounce 0〜0.25。弾ませるのはキャラだけ |
| 9 | **留守のあいだも生きている** | ねこあつめは不在を罰しない（[Medium](https://medium.com/@CarrotCreative/neko-atsume-the-cult-of-collecting-cats-c4bee5a9cb0b)）。Finch はウィジェットの中で昼は冒険、夜は眠る（[Deconstructor of Fun](https://www.deconstructoroffun.com/blog/x0hd2ssr80y5n7gv0w967pg7hwd7tl)） | おるすばん：3匹が寄りそって留守番している絵と「家は だいじょうぶ」。ウィジェットはまだ |
| 10 | **時間帯で世界が変わる** | ポケモンスリープは曲を朝・昼・夜で作り分けた（[株式会社ポケモン](https://corporate.pokemon.co.jp/en/topics/detail/t-9/)） | もともと和紙（昼）と墨の夜を時刻で切り替えている。顔も種の昼夜で（フトアゴは夜に眠り、レオパとクレスは昼にうとうと） |
| 11 | **補助の操作は SF Symbols の動きで** | [WWDC23 10258](https://developer.apple.com/videos/play/wwdc2023/10258/) | 照明の電球は bounce、おるすばんの切り替えは replace |

## 避けるもの

- **罪悪感で引き戻す通知**（[Duolingo への批判](https://uxdesign.cc/20-days-of-emotional-blackmail-from-duolingo-4f566523e3c5)）。Finch の「ペットは死なない」（[FAQ](https://befinch.notion.site/Finch-FAQ-474652d0123d4883ac7a0cd6c8f5aa70)、未確認：検索の抜粋だけ）
- **目的を歪める報酬**。ポケモンスリープは早寝・夜更かしを報酬にしなかった（上の t-9）。ここに当てはめると、**ごはんや記録の回数をほめると、あげすぎを誘う**。ほめるのは「ふつうが続いた」ことだけ
- **よく押すものに毎回の演出**。HIG の Motion と Haptics の両方が戒めている。記録は軽い顔の差し替えだけ、動画はお祝いだけ

## 未確認

- Finch で鳥をタップしたときの具体的な反応
- Streak Freeze で「離脱 21% 減」という数字（二次資料だけ）
- たまごっちのアプリは調べていない
- `SensoryFeedback.press` / `release` は iOS 18 で使えるか確かめていないので、使っていない
