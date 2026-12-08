"""聞かれたら答える（iot/voice_qa.py）の仕様。値と文の組み立てだけを見る（実機は要らない）。"""
import pathlib, sys

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "iot"))
from voice_qa import answer, load_cages  # noqa: E402

CAGES = load_cages()


def test_温度を聞かれたら温度だけ答える():
    r = answer("温度は？", {"stackchan": (25.8, 53.0)}, CAGES)
    assert r == "😊ここは25.8度。ちょうどいいよ。"


def test_湿度を聞かれたら湿度だけ答える():
    assert answer("湿度どう？", {"stackchan": (25.8, 53.0)}, CAGES) == "😊ここは湿度53パーセント。ちょうどいいよ。"


def test_様子を聞かれたら両方():
    assert answer("様子はどう？", {"stackchan": (25.8, 53.0)}, CAGES) == "😊ここは25.8度、湿度53パーセント。ちょうどいいよ。"


def test_暑すぎれば驚いた声():
    r = answer("温度は？", {"stackchan": (33.0, 40.0)}, CAGES)
    assert r.startswith("😲") and "暑すぎる" in r


def test_湿りすぎなら換気を頼む():
    r = answer("湿度は？", {"stackchan": (25.0, 70.0)}, CAGES)
    assert r.startswith("🤔") and r.endswith("換気してね。")


def test_聞かれていないほうの外れは混ぜない():
    # 湿度が高くても、温度を聞かれたら温度の気持ちで答える
    assert answer("温度は？", {"stackchan": (25.0, 70.0)}, CAGES) == "😊ここは25.0度。ちょうどいいよ。"


def test_聞こえなければ聞き直しを頼む():
    assert "もういっかい" in answer("", {"stackchan": (25.0, 50.0)}, CAGES)


def test_分からなくても値は答える():
    r = answer("ラーメン食べたい", {"stackchan": (25.0, 50.0)}, CAGES)
    assert "よく分からなかった" in r and "25.0度" in r


def test_測っていない子の名前には正直に言う():
    r = answer("とろびは元気？", {"stackchan": (25.0, 50.0)}, CAGES)
    assert "とろびのケージは、まだ測れていないの。" in r and "25.0度" in r


def test_温度計が読めなければそう言う():
    assert answer("温度は？", {}, CAGES).startswith("😢")
