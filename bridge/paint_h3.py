"""Single offline MiniMax H3 still using only the user's installed ComfyUI modules.
Run from atelier.py, inside its own bounded process. No server or UI; never
loads any image inputs, audio decoder, video writer, or network node.
"""
import os,sys,logging,json,gc,time,ctypes
from pathlib import Path
job=Path(sys.argv[1]).resolve()
local=Path(sys.argv[2]).resolve()
folder=local/'runtime'/'ComfyUI-source-0.45'/'ComfyUI'
dst=job.parent/'atelier'/'output'
dst.mkdir(exist_ok=True,parents=True)
sys.path.insert(0,str(folder))
sys.argv=[str(folder/'main.py'),'--models-directory',str(local/'models'),
 '--disable-auto-launch','--offline','--disable-assets','--disable-all-custom-nodes',
 '--disable-pinned-memory','--vram-headroom',os.environ.get('RAINHOUSE_VRAM_RESERVE','7.45'),'--disable-async-offload','--disable-cuda-malloc','--fast-disk','--cache-none',
 '--output-directory',str(dst),'--database-url','sqlite:///:memory:','--preview-method','none']
logging.basicConfig(level=logging.INFO,format='%(levelname)s %(message)s')
started=time.monotonic()
def tag(stage):
 try:
  import psutil
  m=psutil.Process().memory_info()
  print("Worker private/WSS MB",int(m.private/1048576),int(m.rss/1048576))
 except Exception:pass
 if "torch" in globals():print("GPU free MB",int(torch.cuda.mem_get_info()[0]/1048576),"reserved",int(torch.cuda.memory_reserved()/1048576),flush=True)
 print("stage",stage,"seconds",round(time.monotonic()-started,1),flush=True)
tag('startup')
import comfy.options
comfy.options.enable_args_parsing()
import folder_paths
from comfy.cli_args import args
import cuda_malloc
import comfy_aimdo.control
comfy_aimdo.control.init(simple_vram_headroom=None,nvml_pressure=True)
import torch
import nodes,comfy.model_management as mm,comfy.model_patcher,comfy.memory_management,comfy.utils,comfy.sd
from comfy_extras import nodes_custom_sampler as sampler
from comfy_extras import nodes_minimax_h3 as h3
if not comfy_aimdo.control.init_devices((d.index,int(args.vram_headroom*1024**3)) for d in mm.get_all_torch_devices()):
 raise RuntimeError("dynamic loading unavailable")
comfy.model_patcher.CoreModelPatcher=comfy.model_patcher.ModelPatcherDynamic
comfy.memory_management.aimdo_enabled=True
folder_paths.set_output_directory(str(dst))
details=json.loads(job.read_text(encoding="utf-8-sig"))
seed=int(details["seed"])&0x7fffffff
side=int(details.get("size",512))
def trim():
 mm.unload_all_models()
 gc.collect()
 mm.soft_empty_cache(force=True)
def stream_text_rows(encoder):
 # The installed H3 text encoder has a 151936 x 5120 INT8 lookup table.
 # Fetch exactly the rows for this prompt with the stock host_rows operation.
 # This object exists only in this one worker; no model file or library is changed.
 for table in encoder.cond_stage_model.modules():
  if (isinstance(table,torch.nn.Embedding) and table.num_embeddings==151936
      and table.embedding_dim==5120 and getattr(table,'quant_format','')=='int8_tensorwise'
      and callable(getattr(table,'host_rows',None)) and not getattr(table,'weight_function',[])):
   table.forward=table.host_rows
   print('Staging only requested vocabulary rows',flush=True)
   break
def run():
 tag('text')
 # This is H3's own packaged multimodal text encoder. No extra LLM call.
 encoder=nodes.CLIPLoader().load_clip("qwen3vl_32b_minimax_h3_nvfp4_awq.safetensors","minimax")[0]
 stream_text_rows(encoder)
 tag("conditioning")
 cond,state=h3.MiniMaxH3ImageToVideo.execute(encoder,None,details["prompt"],side,side,5).result
 tag("conditioning_done")
 del encoder
 trim()
 tag('sampling')
 model=nodes.UNETLoader().load_unet("MiniMax_H3_FL2VA_pruned_nvfp4-clean.safetensors","default")[0]
 guider=sampler.BasicGuider.execute(model,cond)[0]
 noise=sampler.RandomNoise.execute(seed)[0]
 engine=sampler.KSamplerSelect.execute("res_multistep")[0]
 schedule=sampler.BasicScheduler.execute(model,"simple",20,1.)[0]
 tag("denoise")
 raw=sampler.SamplerCustomAdvanced.execute(noise,guider,engine,schedule,state)[0]
 tag("sampled")
 # Keep only the visual latent. Decode a single artboard from the shortest
 # supported H3 temporal context (5 frames). Never store the other streams.
 raw={'samples':raw["samples"].unbind()[0]}
 del model,guider,engine,schedule,state,cond,noise
 trim()
 tag('linen')
 vaepath=local/"models"/"vae"/"minimax_h3_video_vae_int8_convrot.safetensors"
 weights,meta=comfy.utils.load_torch_file(str(vaepath),return_metadata=True)
 visual={k:v for k,v in weights.items() if not k.startswith(("encoder.","quant_conv."))}
 del weights
 vae=comfy.sd.VAE(sd=visual,metadata=meta)
 vae.throw_exception_if_invalid()
 frames=nodes.VAEDecode().decode(vae,raw)[0]
 assert frames.ndim==4 and tuple(frames.shape[1:3])==(side,side)
 frame=frames[frames.shape[0]//2:frames.shape[0]//2+1]
 assert frame.isfinite().all() and frame.std()>.013
 nodes.SaveImage().save_images(frame,filename_prefix=job.name[:-len('.job.json')])
 tag('ok')
if __name__=='__main__':
 with torch.inference_mode():run()
