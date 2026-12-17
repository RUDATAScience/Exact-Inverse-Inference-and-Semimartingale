import numpy as np

def sample_lattice_integers(dist_id, params_dict, rng, size):
    M = int(params_dict["scale_M"])
    if dist_id in ("D1_BIN_SPARSE", "D2_BIN_SYM"):
        return rng.binomial(int(params_dict["m"]), float(params_dict["q"]), size=size).astype(np.int64), M
    elif dist_id == "D3_HIGH_SKEW_KURT":
        raw = rng.lognormal(mean=float(params_dict["mu"]), sigma=float(params_dict["sigma"]), size=size)
        return np.maximum(1, np.rint(raw * M)).astype(np.int64), M
    elif dist_id == "D4_HIGH_KURT_SYM":
        raw = float(params_dict["loc"]) + float(params_dict["scale"]) * rng.standard_t(df=float(params_dict["nu"]), size=size)
        return np.maximum(1, np.rint(np.abs(raw) * M)).astype(np.int64), M
    elif dist_id == "D5_LOW_SKEW_KURT":
        raw = 0.2 + 2.0 * rng.beta(float(params_dict["alpha"]), float(params_dict["beta"]), size=size)
        return np.maximum(1, np.rint(raw * M)).astype(np.int64), M
    elif dist_id == "D6_NORMAL":
        raw = rng.normal(loc=float(params_dict["mu"]), scale=float(params_dict["sigma"]), size=size)
        return np.maximum(1, np.rint(np.abs(raw) * M)).astype(np.int64), M
    raise ValueError(f"Unknown dist_id: {dist_id}")
