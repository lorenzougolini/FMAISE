#!/usr/bin/env python3
# -*- coding: utf-8 -*-

import os, re, subprocess, shutil, time
from pathlib import Path
import atexit

# ===== CONFIGURAZIONE =====
N = 6                                  # lunghezza di prob_p
VERIFYTA = shutil.which("C:\\Program Files\\UPPAAL-5.0.0\\app\\bin\\verifyta.exe")    # path di verifyta nel PATH
MODEL_TEMPLATE = Path("C:\\Users\\simia\\Desktop\\UPPAAL_AIagent.xml")   # contiene i marker /* PROB_START */ ... /* PROB_END */
MODEL_XML       = Path("C:\\Users\\simia\\Desktop\\model.xml")           # verrà sovrascritto
QUERY_FILE      = Path("C:\\Users\\simia\\Desktop\\queries.q")

# Scrivi tutto l'output del programma su file (log)
OUTPUT_LOG      = Path("C:\\Users\\simia\\Desktop\\UPPAAL_optimizer_output.txt")
TEE_CONSOLE     = True  # True per scrivere sia su console che su file
# ==========================


TIMEOUT_SEC     = 60* 30
MAX_BB_EVAL = 100000  # massimo numero di valutazioni della black-box (NOMAD)
TARGET_PROB     = 0.90 # Soglia minima di probabilità per considerare la proprietà soddisfatta
# Opzioni SMC extra per verifyta (esempi: ["-S","20000","-u","0.01"]) – lasciale [] per default
SMC_ARGS        = []

# --- Tee per redirigere stdout/stderr su file (in append) ---
class _Tee:
    def __init__(self, file_path: str, tee_console: bool = False, mode: str = "a", encoding: str = "utf-8"):
        import sys as _sys
        self._f = open(file_path, mode, encoding=encoding, buffering=1)
        self._tee = tee_console
        self._cout = _sys.__stdout__
        self._cerr = _sys.__stderr__
    def write(self, data):
        try:
            self._f.write(data)
        except Exception:
            pass
        if self._tee:
            try:
                self._cout.write(data)
            except Exception:
                pass
    def flush(self):
        try:
            self._f.flush()
        except Exception:
            pass
        if self._tee:
            try:
                self._cout.flush()
            except Exception:
                pass
    def close(self):
        try:
            self._f.close()
        except Exception:
            pass

# --- utilità ---
def clamp01(x): 
    return max(0.0, min(1.0, float(x)))

def _format_vals(vals):
    # stampa come double compatibili con UPPAAL SMC
    out = []
    for v in vals:
        s = f"{float(v):.8f}".rstrip('0').rstrip('.')
        if s == "": s = "0"
        out.append(s)
    return ", ".join(out)

def build_decls(prob_p, prob_pp):
    """Costruisce dichiarazioni UPPAAL con probabilità double in [0,1].
    prob_n = 1 - prob_p, prob_nn = 1 - prob_pp.
    """
    p = [clamp01(v) for v in prob_p]
    n = [1.0 - v for v in p]
    pp = clamp01(prob_pp)
    nn = 1.0 - pp
    lines = []
    lines.append(f"double prob_p[{len(prob_p)}] = {{ { _format_vals(p) } }};")
    lines.append(f"double prob_n[{len(prob_p)}] = {{ { _format_vals(n) } }};")
    lines.append(f"const double prob_pp = { _format_vals([pp]) };")
    lines.append(f"const double prob_nn = { _format_vals([nn]) };")
    return "\n".join(lines)

def instantiate_model(decls_text):
    xml = MODEL_TEMPLATE.read_text(encoding="utf-8")
    new_xml = re.sub(
        r"/\*\s*PROB_START\s*\*/.*?/\*\s*PROB_END\s*\*/",
        f"/* PROB_START */\n{decls_text}\n/* PROB_END */",
        xml, flags=re.DOTALL
    )
    MODEL_XML.write_text(new_xml, encoding="utf-8")

def _parse_smc_probability(text: str):
    """Prova a estrarre una probabilità dall'output di verifyta.
    Preferisce il bound inferiore dell'intervallo [lo, hi]; fallback a "Probability = x"; infine a pattern "<= x".
    Ritorna float in [0,1] o None.
    """
    import re as _re
    # Intervallo [lo, hi]
    m = _re.search(r"\[\s*([0-9]*\.?[0-9]+)\s*,\s*([0-9]*\.?[0-9]+)\s*\]", text)
    if m:
        try:
            lo = float(m.group(1))
            return clamp01(lo)
        except Exception:
            pass
    # Probability = x
    m = _re.search(r"Probability\s*=\s*([0-9]*\.?[0-9]+)", text, _re.IGNORECASE)
    if m:
        try:
            return clamp01(float(m.group(1)))
        except Exception:
            pass
    # Pattern "<= x" ASCII (meno robusto)
    m = _re.search(r"<=\s*([0-9]*\.?[0-9]+)", text)
    if m:
        try:
            return clamp01(float(m.group(1)))
        except Exception:
            pass
    # Pattern con simbolo Unicode '≤'
    m = _re.search(r"≤\s*([0-9]*\.?[0-9]+)", text)
    if m:
        try:
            return clamp01(float(m.group(1)))
        except Exception:
            pass
    return None

def verify_property():
    if not VERIFYTA:
        raise RuntimeError("verifyta non trovato nel PATH")
    cmd = [VERIFYTA]
    if SMC_ARGS:
        cmd += list(map(str, SMC_ARGS))
    cmd += [str(MODEL_XML), str(QUERY_FILE)]
    try:
        run = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                             text=True, timeout=TIMEOUT_SEC, check=False)
    except subprocess.TimeoutExpired:
        return None, "TIMEOUT"
    out = run.stdout or ""
    # Estrai probabilità SMC (lower bound se disponibile)
    prob = _parse_smc_probability(out)
    #print(out,prob)
    return prob, out

# ========= PyNomad =========
import sys
# Support both module names: 'pynomad' and 'PyNomad'
nomad = None
nomad_mode = None  # 'bbo' for 2-arg API, 'low' for 5-arg API
try:
    import pynomad as _nm
    nomad = _nm
    nomad_mode = 'bbo'  # optimize(fun, params)
except Exception:
    try:
        import PyNomad as _nm
        nomad = _nm
        nomad_mode = 'low'  # optimize(fun, x0, lower, upper, params)
    except Exception:
        nomad = None
        nomad_mode = None
 

def _to_list_x(x):
    """Converte il punto x (lista o PyNomad EvalPoint) in una lista di float."""
    # Già lista/tupla
    if isinstance(x, (list, tuple)):
        return [float(v) for v in x]
    # Oggetto con metodo get_x()
    if hasattr(x, 'get_x') and callable(getattr(x, 'get_x')):
        try:
            vals = x.get_x()
            return [float(v) for v in vals]
        except Exception:
            pass
    # Oggetto con size() e get_coord(i)
    if hasattr(x, 'size') and callable(getattr(x, 'size')):
        n = int(x.size())
        vals = []
        getc = getattr(x, 'get_coord', None)
        if callable(getc):
            for i in range(n):
                vals.append(float(getc(i)))
            return vals
        # Prova accesso indicizzato
        try:
            for i in range(n):
                vals.append(float(x[i]))
            return vals
        except Exception:
            pass
    # Iterabile generico
    try:
        return [float(v) for v in list(x)]
    except Exception:
        return None

def bb_eval(x):
    """
    Callback NOMAD.
    - Se x è un PyNomadEvalPoint: scrive gli output con x.setBBO("h f".encode('UTF-8')) e ritorna 1/0.
    - In alternativa, se x è lista/tupla: ritorna ([h, f], 1/0).
    """
    # Caso PyNomad low-level: EvalPoint con setBBO
    if hasattr(x, 'size') and hasattr(x, 'get_coord') and hasattr(x, 'setBBO'):
        try:
            dim = int(x.size())
            vals = [float(x.get_coord(i)) for i in range(dim)]
            if len(vals) < N + 1:
                x.setBBO(b"1e20 1e20")
                return 0
            prob_p = [clamp01(v) for v in vals[:N]]
            prob_pp = clamp01(vals[N])
            decls = build_decls(prob_p, prob_pp)
            instantiate_model(decls)
            prob, raw = verify_property()
            if prob is None:
                x.setBBO(b"1e20 1e20")
                return 0
            # vincolo SMC: vogliamo prob >= TARGET_PROB  -> h = max(0, TARGET_PROB - prob)
            h = max(0.0, TARGET_PROB - float(prob))
            f = sum(prob_p) + prob_pp
            x.setBBO(f"{h} {f}".encode("UTF-8"))
            return 1
        except Exception:
            try:
                x.setBBO(b"1e20 1e20")
            except Exception:
                pass
    if not x_list or len(x_list) < N + 1:
        return ([1e20, 1e20], 0)
    prob_p = [clamp01(v) for v in x_list[:N]]
    prob_pp = clamp01(x_list[N])
    try:
        decls = build_decls(prob_p, prob_pp)
        instantiate_model(decls)
        prob, raw = verify_property()
        if prob is None:
            return ([1e20, 1e20], 0)
        h = max(0.0, TARGET_PROB - float(prob))
        f = sum(prob_p) + prob_pp
        return ([h, f], 1)
    except Exception:
        return ([1e20, 1e20], 0)

def main(filename, timeout_sec=TIMEOUT_SEC, max_bb_eval=MAX_BB_EVAL, target_prob=TARGET_PROB):
    # --- setup logging: tutto ciò che viene stampato va su file in append ---
    try:
        OUTPUT_LOG.parent.mkdir(parents=True, exist_ok=True)
    except Exception:
        pass
    try:
        _tee = _Tee(str(OUTPUT_LOG), tee_console=TEE_CONSOLE, mode="a", encoding="utf-8")
        sys.stdout = _tee
        sys.stderr = _tee
        atexit.register(lambda: getattr(sys.stdout, "close", lambda: None)())
        print(f"=== Avvio run: {time.strftime('%Y-%m-%d %H:%M:%S')} ===")
    except Exception:
        # In caso di errore nel logging, continua senza interrompere il programma
        pass

    start_time = time.time()
    dim = N + 1
    # Parametri NOMAD (stessa sintassi dei .nomad)
    params = [
        f"DIMENSION {dim}",
        "BB_OUTPUT_TYPE PB OBJ",
        f"MAX_BB_EVAL {MAX_BB_EVAL}",
        # Bounds e start passati direttamente all'API Python
    ]

    # Avvia ottimizzazione
    # API PyNomad: optimize(fun, x0, lower_bound, upper_bound, params)
    x0 = [0.5] * dim
    lower = [0.0] * dim
    upper = [0.5] * dim
    # Firma PyNomad installata: optimize(fun, x0, lower, upper, params)
    result = None
    use_nomad = (nomad is not None)
    if use_nomad:
        try:
            if nomad_mode == 'bbo':
                # 2-arg API: optimize(fun, params)
                result = nomad.optimize(bb_eval, params)
            else:
                # low-level API: optimize(fun, x0, lower, upper, params)
                result = nomad.optimize(bb_eval, x0, lower, upper, params)
        except Exception as e:
            print(f"PyNomad optimize fallita: {e}")
            result = None
    else:
        if nomad is None:
            print("PyNomad non disponibile nell'ambiente corrente.")
        elif sys.version_info >= (3,12):
            print(f"Python {sys.version.split()[0]} non compatibile con PyNomad installato; salto a fallback.")

    # Stampa risultato finale
    x_best = None
    out_best = None
    best = None
    if isinstance(result, dict):
        # PyNomadBBO-style
        best = result.get("best_feas") or result.get("best")
        if best and ("x" in best or "bb_out" in best):
            x_best = best.get("x")
            out_best = best.get("bb_out")
        # Low-level PyNomad style
        if not x_best and all(k in result for k in ("x_best","f_best","h_best")):
            x_best = result.get("x_best")
            out_best = [result.get("h_best"), result.get("f_best")]
    elif isinstance(result, (list, tuple)):
        # Possibile forma: (x_best, bb_out, *rest)
        if len(result) >= 2 and isinstance(result[0], (list, tuple)) and isinstance(result[1], (list, tuple)):
            x_best = list(result[0])
            out_best = list(result[1])

    # Nessun fallback: si richiede l'uso esclusivo di NOMAD

    if not x_best:
        print("Nessuna soluzione trovata da NOMAD.")
        elapsed = time.time() - start_time
        print(f"Tempo totale: {elapsed:.2f} s")
        return

    prob_p_star = x_best[:N]
    prob_pp_star = x_best[N]
    print("\n=== MIGLIOR SOLUZIONE TROVATA ===")
    print(f"prob_p*: {prob_p_star}")
    try:
        print(f"prob_pp*: {float(prob_pp_star):.6f}")
    except Exception:
        print(f"prob_pp*: {prob_pp_star}")
    if out_best is not None and len(out_best) >= 2:
        print(f"vincolo h (PB): {out_best[0]}   obiettivo f: {out_best[1]}")
    else:
        print("Output BB non disponibile o in formato inatteso.")

    elapsed = time.time() - start_time
    print(f"Tempo totale: {elapsed:.2f} s")
    # Scrivi i risultati su file
    output_path = filename
    with output_path.open("a", encoding="utf-8") as f:
        f.write(f"\nTimeout: {TIMEOUT_SEC}, MAX_BB_EVAL: {MAX_BB_EVAL}, TARGET_PROB: {TARGET_PROB}\n")
        f.write("=== MIGLIOR SOLUZIONE TROVATA ===\n")
        f.write(f"prob_p*: {prob_p_star}\n")
        try:
            f.write(f"prob_pp*: {float(prob_pp_star):.6f}\n")
        except Exception:
            f.write(f"prob_pp*: {prob_pp_star}\n")
        if out_best is not None and len(out_best) >= 2:
            f.write(f"vincolo h (PB): {out_best[0]}   obiettivo f: {out_best[1]}\n")
        else:
            f.write("Output BB non disponibile o in formato inatteso.\n")
        f.write(f"Tempo totale: {elapsed:.2f} s\n")

if __name__ == "__main__":
    
    #TIMEOUT_SEC     = 30
    #MAX_BB_EVAL     = 10  # massimo numero di valutazioni della black-box (NOMAD)
    TARGET_PROB     = 0.90 # Soglia minima di probabilità per considerare la proprietà soddisfatta
    #main()
    #
    #TIMEOUT_SEC     = 1400
    #MAX_BB_EVAL     = 10 
    #main()
    
    bb_val=[10,20,40,80,100,150,200,250,300,350,400,500,600,700,800,1000,1500,2000,3000,5000,10000,20000,50000,100000]
    timeout=[100,500,1000,3600]
    file = Path(f"C:\\Users\\simia\\Desktop\\risultati_{str(int(time.time()))}.txt")
    for bb in bb_val:
        for times in timeout:
            TIMEOUT_SEC     = times
            MAX_BB_EVAL     = bb
            main(filename=file)

