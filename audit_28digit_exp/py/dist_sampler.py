import json
import numpy as np

def sample_lattice_integers(dist_id, params_dict, rng, size):
    """
    指定されたランダム母数に基づき、共通分母 scale_M 上の非負整数分子 K (X = K / scale_M) を生成する。
    これにより POSIX awk 側では 1ビットの丸め誤差もない厳密有理真値が定まり、
    Python 側では float32 / float64 変換・演算誤差を純粋に計測できる。
    """
    M = int(params_dict["scale_M"])
    if dist_id in ("D1_BIN_SPARSE", "D2_BIN_SYM"):
        K = rng.binomial(int(params_dict["m"]), float(params_dict["q"]), size=size)
        return K.astype(np.int64), M
    elif dist_id == "D3_HIGH_SKEW_KURT":
        raw = rng.lognormal(mean=float(params_dict["mu"]), sigma=float(params_dict["sigma"]), size=size)
        K = np.maximum(1, np.rint(raw * M)).astype(np.int64)
        return K, M
    elif dist_id == "D4_HIGH_KURT_SYM":
        raw = float(params_dict["loc"]) + float(params_dict["scale"]) * rng.standard_t(df=float(params_dict["nu"]), size=size)
        K = np.maximum(1, np.rint(np.abs(raw) * M)).astype(np.int64)
        return K, M
    elif dist_id == "D5_LOW_SKEW_KURT":
        raw = 0.2 + 2.0 * rng.beta(float(params_dict["alpha"]), float(params_dict["beta"]), size=size)
        K = np.maximum(1, np.rint(raw * M)).astype(np.int64)
        return K, M
    elif dist_id == "D6_NORMAL":
        raw = rng.normal(loc=float(params_dict["mu"]), scale=float(params_dict["sigma"]), size=size)
        K = np.maximum(1, np.rint(np.abs(raw) * M)).astype(np.int64)
        return K, M
    raise ValueError(f"Unknown dist_id: {dist_id}")
