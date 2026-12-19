"""Offline, one painting at a time. No API credentials or shared queue.
Uses the local H3 installation solely for its model files and runtime. The
short temporal model is conditioned on plain text only. Decode one still,
never connect a sound decoder or muxer. No web service stays running.
"""
import os

# The isolated coordinator needs only the standard library. Keep the optional
# dialogue key out of its environment and pass only runtime settings to H3.
os.environ.pop("DEEPSEEK_API_KEY", None)
import argparse,ctypes as C,json,re,subprocess,sys,time,hashlib
from pathlib import Path
from ctypes import wintypes as W
GiB=1024**3
KB=C.WinDLL("kernel32",use_last_error=True)
class Memory(C.Structure):
    _fields_=[("length",W.DWORD),("load",W.DWORD)]+[(k,C.c_uint64) for k in ("total","free","limit","available","virtual","free_virtual","extra")]
def available():
    info=Memory()
    info.length=C.sizeof(info)
    if not KB.GlobalMemoryStatusEx(C.byref(info)):raise OSError("Cannot measure free memory")
    return round(info.available/GiB,3)
class BasicLimits(C.Structure):
    _fields_=[("process_time",C.c_int64),("job_time",C.c_int64),("flags",W.DWORD),
              ("minimum",C.c_size_t),("maximum",C.c_size_t),("active",W.DWORD),
              ("affinity",C.c_size_t),("priority",W.DWORD),("scheduling",W.DWORD)]
class Limits(C.Structure):
    _fields_=[("basic",BasicLimits),("counters",C.c_uint64*6),("process",C.c_size_t),
              ("job",C.c_size_t),("peak_process",C.c_size_t),("peak_job",C.c_size_t)]
KB.CreateJobObjectW.restype=W.HANDLE
KB.SetInformationJobObject.argtypes=[W.HANDLE,C.c_int,C.c_void_p,W.DWORD]
KB.QueryInformationJobObject.argtypes=[W.HANDLE,C.c_int,C.c_void_p,W.DWORD,C.c_void_p]
KB.AssignProcessToJobObject.argtypes=[W.HANDLE,W.HANDLE]
KB.OpenProcess.restype=W.HANDLE
KB.WaitForSingleObject.argtypes=[W.HANDLE,W.DWORD]
KB.CloseHandle.argtypes=[W.HANDLE]
KB.CreateMutexW.restype=W.HANDLE
KB.CreateMutexW.argtypes=[C.c_void_p,W.BOOL,W.LPCWSTR]
def job(cap):
    handle=KB.CreateJobObjectW(None,None)
    lim=Limits()
    lim.basic.flags=0x2000|0x200 # stop only our own tree on close and cap total commit
    lim.job=int(cap*GiB)
    if not handle or not KB.SetInformationJobObject(handle,9,C.byref(lim),C.sizeof(lim)):
        raise OSError("Cannot create isolated worker")
    return handle
class Failure(Exception):pass
class Server:
    def __init__(self,root,shared,trace,owner=0):
        self.root=root
        self.shared=shared
        self.log=trace
        self.proc=None
        self.scope=None
        self.min_free=available()
        self.peak=0.0
        self.owner=KB.OpenProcess(0x100000,False,owner) if owner>0 else None
        if owner>0 and not self.owner:raise Failure("game_closed")
    def launch(self,request):
        runtime=self.root/"runtime"/"ComfyUI-source-0.45"
        py=runtime/".venv"/"Scripts"/"python.exe"
        entry=Path(__file__).with_name("paint_h3.py")
        if not py.is_file() or not entry.is_file():raise Failure("no_runtime")
        cap=min(34.,available()-1.42)
        if cap<5.32:raise Failure("ram")
        # Restrict the private H3 process, never change the user's ComfyUI
        # options or page file. Leave more VRAM free on a busy desktop.
        headroom=round(min(12.36,7.45+max(0.,6.92-cap)*2.67),2)
        self.scope=job(cap)
        args=[str(py),"-s","-B","-u","-X","utf8",str(entry),str(request),str(self.root)]
        allowed = {
            "SYSTEMROOT", "WINDIR", "SYSTEMDRIVE", "COMSPEC", "PATH", "PATHEXT",
            "PROGRAMFILES", "PROGRAMFILES(X86)", "PROGRAMDATA", "USERPROFILE",
            "APPDATA", "LOCALAPPDATA", "TEMP", "TMP", "NUMBER_OF_PROCESSORS",
            "PROCESSOR_ARCHITECTURE", "CUDA_PATH", "CUDA_HOME", "CUDA_VISIBLE_DEVICES",
            "CUDA_MODULE_LOADING", "CUDA_CACHE_PATH", "TORCH_HOME", "OMP_NUM_THREADS",
        }
        env = {k: v for k, v in os.environ.items() if k.upper() in allowed}
        env.update(RAINHOUSE_VRAM_RESERVE=str(headroom),PYTHONUTF8="1",HF_HUB_OFFLINE="1",TRANSFORMERS_OFFLINE="1",HF_HUB_DISABLE_TELEMETRY="1")
        self.log.write(("Available commit %.3f GiB, renderer budget %.3f GiB, H3 VRAM headroom %.2f GiB\n"%(available(),cap,headroom)).encode())
        self.log.flush()
        self.proc=subprocess.Popen(args,cwd=runtime,env=env,stdin=subprocess.DEVNULL,stdout=self.log,stderr=self.log,creationflags=subprocess.CREATE_NO_WINDOW|subprocess.BELOW_NORMAL_PRIORITY_CLASS)
        if not KB.AssignProcessToJobObject(self.scope,int(self.proc._handle)):
            self.proc.terminate()
            raise Failure("isolation")
    def check(self):
        if self.owner and KB.WaitForSingleObject(self.owner,0)==0:raise Failure("game_closed")
        free=available()
        self.min_free=min(self.min_free,free)
        if free<1.22:raise Failure("ram")
    def close(self):
        if self.scope:
            info=Limits()
            if KB.QueryInformationJobObject(self.scope,9,C.byref(info),C.sizeof(info),None):
                self.peak=info.peak_job/GiB
                self.log.write(("Process tree peak %.3f GiB\n"%(info.peak_job/GiB)).encode())
                self.log.flush()
            KB.CloseHandle(self.scope)
        if self.owner:KB.CloseHandle(self.owner)
        if self.proc:
            try:self.proc.wait(12)
            except subprocess.TimeoutExpired:pass
def paint(s,request,out,status):
    s.launch(out.with_suffix(".job.json"))
    status("sampling")
    start=time.monotonic()
    while s.proc.poll() is None:
        if time.monotonic()-start>690:raise Failure("timeout")
        time.sleep(.6)
        s.check()
    if s.proc.returncode:
        with Path(s.log.name).open("rb") as f:
            f.seek(max(0,f.seek(0,2)-2140))
            msg=f.read().lower()
        raise Failure("ram" if s.min_free<1.85 or b"out of memory" in msg else "inference")
    pics=list((s.shared/"output").glob(out.stem+"_*.png"))
    if not pics:raise Failure("not_image")
    file=max(pics,key=lambda p:p.stat().st_mtime_ns)
    b=file.read_bytes()
    sz=request["size"]
    if len(b)<1200 or len(b)>12*1024**2 or b[:8]!=b"\x89PNG\r\n\x1a\n" or b[16:24]!=(sz.to_bytes(4,"big")*2):raise Failure("not_image")
    if out.exists():raise Failure("already_saved")
    file.replace(out)
    return hashlib.sha256(b).hexdigest()
def save(path,obj):
    fresh=path.with_suffix(".part")
    fresh.write_text(json.dumps(obj,ensure_ascii=True,indent=1),encoding="utf-8")
    for _ in range(24):
        try:fresh.replace(path);return
        except PermissionError:time.sleep(.043)
    raise Failure("file_busy")
def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("job",type=Path)
    parser.add_argument("--local",type=Path,required=True)
    parser.add_argument("--game",type=int,default=0)
    args=parser.parse_args()
    file=args.job.resolve()
    if not re.fullmatch(r"[a-z0-9_]{5,92}\.job\.json",file.name):return 2
    out=file.with_suffix("").with_suffix(".png")
    state=out.with_suffix(".state.json")
    start=time.monotonic()
    def status(label,**kw):
        save(state,{"state":label,"seconds":round(time.monotonic()-start,2),"free":available(),**kw})
    mutex=KB.CreateMutexW(None,True,"Local\\RainHouseMiniMaxH3Painting")
    if not mutex or C.get_last_error()==183:
        # Do not overwrite another worker's progress for this exact file.
        try: active=json.loads(state.read_text(encoding="utf-8-sig")).get("state")
        except (ValueError,OSError):active=None
        if active not in ("sampling","starting","finished"):status("busy",launched=False)
        if mutex:KB.CloseHandle(mutex)
        return 1
    try:
        if out.is_file() and state.exists():
            prev=json.loads(state.read_text(encoding="utf-8-sig"))
            if prev.get("state")=="finished" and prev.get("sha256")==hashlib.sha256(out.read_bytes()).hexdigest():return 0
            raise Failure("damaged")
        status("starting")
        details=json.loads(file.read_text(encoding="utf-8-sig"))
        text=details["prompt"]
        if not text.isascii() or len(text)>1650 or not 20<len(text) or any(ord(c)<32 for c in text):raise Failure("input")
        details["seed"]=int(details["seed"])&0x7fffffff
        details["size"]=int(details.get("size",512))
        if details["size"] not in (448,512,576,640,704,768,832):raise Failure("size")
        hub=file.parent/"atelier"
        hub.mkdir(exist_ok=True)
        with (hub/"latest.log").open("wb") as trace:
            server=Server(args.local.resolve(),hub,trace,args.game)
            try:
                digest=paint(server,details,out,status)
            finally:server.close()
        status("finished",sha256=digest,minimum_free=server.min_free,model="MiniMax-H3-FL2VA")
        return 0
    except Failure as e:
        used="server" in locals()
        status(str(e),minimum_free=server.min_free if used else available(),
               launched=bool(used and server.proc),peak=round(server.peak,3) if used else 0.)
    except (OSError,ValueError,KeyError,IndexError,TypeError) as e:status("local_error",kind=type(e).__name__)
    finally:KB.CloseHandle(mutex)
    return 1
if __name__=="__main__":sys.exit(main())
