param([string]$Mode, [string]$A, [string]$B, [string]$Out, [string]$Slide, [string]$Overlay, [int]$TextX = 517)
# Mode "build": A = render sobre negro (@ blanco), B = render sobre blanco (@ negro). Genera Out_blanco.png y Out_negro.png con alfa.
# Mode "apply": superpone Overlay (PNG con alfa, 1080x1350) sobre Slide y guarda en Out.
# Mode "luma": devuelve el brillo medio de la franja del @ en Slide.
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Drawing.Imaging; using System.Runtime.InteropServices;
public static class Ov {
  static byte[] Read(Bitmap b, out int stride){ var d=b.LockBits(new Rectangle(0,0,b.Width,b.Height),ImageLockMode.ReadOnly,PixelFormat.Format32bppArgb); stride=d.Stride; var a=new byte[d.Stride*b.Height]; Marshal.Copy(d.Scan0,a,0,a.Length); b.UnlockBits(d); return a; }
  static Bitmap Write(byte[] a,int w,int h){ var b=new Bitmap(w,h,PixelFormat.Format32bppArgb); var d=b.LockBits(new Rectangle(0,0,w,h),ImageLockMode.WriteOnly,PixelFormat.Format32bppArgb); Marshal.Copy(a,0,d.Scan0,a.Length); b.UnlockBits(d); return b; }
  public static void Build(string pa,string pb,string outWhite,string outBlack,int textX){
    var A=new Bitmap(pa); var B=new Bitmap(pb); int w=A.Width,h=A.Height,s; var a=Read(A,out s); var bb=Read(B,out s);
    var ow=new byte[a.Length]; var ok=new byte[a.Length];
    for(int y=0;y<h;y++) for(int x=0;x<w;x++){ int i=y*s+x*4;
      if(x<textX){ // avatar: matting por diferencia (negro vs blanco)
        double al=0; double[] c=new double[3];
        for(int k=0;k<3;k++){ al+=1.0-(bb[i+k]-a[i+k])/255.0; } al/=3; if(al<0)al=0; if(al>1)al=1;
        byte alpha=(byte)Math.Round(al*255);
        for(int k=0;k<3;k++){ double v= al>0.01 ? a[i+k]/al : 0; if(v>255)v=255; ow[i+k]=ok[i+k]=(byte)v; }
        ow[i+3]=ok[i+3]=alpha;
      } else { // texto: blanco sale de A (luminancia), negro sale de B (1 - luminancia)
        double lw=(a[i]+a[i+1]+a[i+2])/765.0; double lk=1.0-(bb[i]+bb[i+1]+bb[i+2])/765.0;
        ow[i]=ow[i+1]=ow[i+2]=255; ow[i+3]=(byte)Math.Round(lw*255);
        ok[i]=ok[i+1]=ok[i+2]=0; ok[i+3]=(byte)Math.Round(lk*255);
      } }
    Write(ow,w,h).Save(outWhite,ImageFormat.Png); Write(ok,w,h).Save(outBlack,ImageFormat.Png); A.Dispose(); B.Dispose();
  }
  public static void Apply(string slide,string overlay,string outp){
    var S=new Bitmap(slide); var O=new Bitmap(overlay); var R=new Bitmap(S.Width,S.Height,PixelFormat.Format32bppArgb);
    using(var g=Graphics.FromImage(R)){ g.DrawImage(S,0,0,S.Width,S.Height); g.DrawImage(O,0,0,S.Width,S.Height); }
    S.Dispose(); O.Dispose(); R.Save(outp,ImageFormat.Png); R.Dispose();
  }
  public static double Luma(string slide){ var S=new Bitmap(slide); int s; var a=Read(S,out s); double t=0; int n=0;
    for(int y=35;y<100;y++) for(int x=440;x<640;x++){ int i=y*s+x*4; t+=0.114*a[i]+0.587*a[i+1]+0.299*a[i+2]; n++; } S.Dispose(); return t/n; }
}
"@
switch ($Mode) {
  'build' { [Ov]::Build($A, $B, "$($Out)_blanco.png", "$($Out)_negro.png", $TextX); 'ok' }
  'apply' { [Ov]::Apply($Slide, $Overlay, $Out); 'ok' }
  'luma'  { [math]::Round([Ov]::Luma($Slide), 1) }
}
