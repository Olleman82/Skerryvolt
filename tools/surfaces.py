"""Seed fields for the sea, ceramic, terracotta and canopy shaders."""
import numpy as np
from pathlib import Path
from PIL import Image
rng=np.random.default_rng(411)
n=512
def band(size):
    src=rng.standard_normal((size,size))
    t=np.arange(n)*size/n
    i=t.astype(int);j=(i+1)%size
    f=t-i
    t=f*f*(3-2*f)
    a=src[:,i]*(1-t)+src[:,j]*t
    return a[i,:]*(1-t[:,None])+a[j,:]*t[:,None]
def fractal(base,k):
    field=sum(band(2**i)*k**(i-base) for i in range(base,10))
    return field/field.std()
height=fractal(3,.69)
fine=fractal(6,.83)
pits=np.maximum(fine-1.6,0)**1.11
relief=height*.19+fine*.075-pits*.42
def slope(a):
    return (np.roll(relief,1,a)-np.roll(relief,-1,a))*.62
image=np.stack([.5+slope(1),.5+slope(0),.5+height*.157,.47+fine*.168],axis=-1)
Image.fromarray(np.uint8(image.clip(0,1)*255)).save(Path(__file__).resolve().parents[1]/'game/art/grain.png')
