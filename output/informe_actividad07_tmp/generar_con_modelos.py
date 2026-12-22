from pathlib import Path
import csv
from reportlab.pdfgen import canvas
from reportlab.pdfbase import pdfmetrics
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.pagesizes import letter
from reportlab.lib.colors import HexColor, black, white
from reportlab.lib.utils import ImageReader
from reportlab.platypus import Paragraph
from reportlab.lib.styles import ParagraphStyle
from reportlab.lib.enums import TA_JUSTIFY
from pypdf import PdfReader
import pypdfium2 as pdfium
from PIL import Image, ImageDraw

root = Path(__file__).resolve().parents[2]
tmp = Path(__file__).resolve().parent
out = root / 'output' / 'pdf' / 'Consolidacion_OfflineFirst_VillarrubiaArduz.pdf'
out.parent.mkdir(parents=True, exist_ok=True)
demo = root / 'output' / 'actividad07_demostracion'
auto = root / 'output' / 'actividad07_android_20261216_095652'
pdfmetrics.registerFont(TTFont('Arial', 'C:/Windows/Fonts/arial.ttf'))
pdfmetrics.registerFont(TTFont('ArialBold', 'C:/Windows/Fonts/arialbd.ttf'))
pdfmetrics.registerFontFamily('Arial', normal='Arial', bold='ArialBold', italic='Arial', boldItalic='ArialBold')
W,H=letter
L,R=99,85
width=W-L-R
blue=HexColor('#003b78')
c=canvas.Canvas(str(out), pagesize=letter)
c.setTitle('Actividad 07 - Ecosistema híbrido offline-first')
c.setAuthor('Sergio Villarrubia Arduz')
style=ParagraphStyle('body',fontName='Arial',fontSize=10.5,leading=15,alignment=TA_JUSTIFY,spaceAfter=5)
small=ParagraphStyle('small',fontName='Arial',fontSize=9,leading=12)

def para(text,y,st=style,x=L,w=width):
 p=Paragraph(text,st); _,h=p.wrap(w, H); p.drawOn(c,x,y-h); return y-h-10

def head(title,page):
 c.setFont('ArialBold',13); c.setFillColor(blue); c.drawString(L,H-62,title); c.setFillColor(black)
 c.setStrokeColor(HexColor('#ced5dd')); c.line(L,H-70,W-R,H-70)
 c.setFont('Arial',8); c.setFillColor(HexColor('#565e66')); c.drawRightString(W-R,30,str(page)); c.setFillColor(black)
 return H-90

def label(text,y):
 c.setFont('ArialBold',10.5); c.drawString(L,y,text); return y-18

def imagefit(path,x,top,w,h):
 img=ImageReader(str(path)); iw,ih=img.getSize(); scale=min(w/iw,h/ih); a,b=iw*scale,ih*scale
 c.drawImage(img,x+(w-a)/2,top-b,width=a,height=b,mask='auto')

def line_text(text,y):
 c.setFont('Arial',10.5); c.drawString(L,y,text); return y-17

def table(headers, rows, x, top, widths, rowheight=27):
 c.setFillColor(HexColor('#e9eef3')); c.rect(x,top-rowheight,sum(widths),rowheight,fill=1,stroke=0)
 c.setFillColor(black); y=top
 for index,row in enumerate([headers]+rows):
  if index: y-=rowheight
  xx=x
  c.setFont('ArialBold' if index==0 else 'Arial',9)
  for val,w in zip(row,widths):
   c.drawString(xx+5,y-17,str(val)); xx+=w
  c.setStrokeColor(HexColor('#d5dbe1')); c.line(x,y-rowheight,x+sum(widths),y-rowheight)
 return top-rowheight*(len(rows)+1)

# Crop screenshots to the relevant editor area for legibility.
for source, dest, box in [('modelo_dart.png','modelo_dart_recorte.png',(65,45,850,785)), ('modelo_cs.png','modelo_cs_recorte.png',(65,45,1050,680)), ('modelo_relacional.png','modelo_relacional_recorte.png',(65,45,1400,680))]:
 Image.open(tmp/source).crop(box).save(tmp/dest)

# Cover follows the supplied UPDS report's institutional branding and Arial.
c.setFillColor(blue); c.setFont('ArialBold',14)
c.drawCentredString(W/2,H-76,'UNIVERSIDAD PRIVADA DOMINGO SAVIO')
c.setFont('ArialBold',12); c.drawCentredString(W/2,H-100,'FACULTAD DE INGENIERÍA')
c.setFont('Arial',11); c.drawCentredString(W/2,H-120,'Ingeniería de Sistemas')
imagefit(tmp/'imagen6.png',W/2-85,H-142,170,145)
c.setFont('ArialBold',15); c.drawCentredString(W/2,469,'ACTIVIDAD 07')
c.setFont('ArialBold',13); c.drawCentredString(W/2,445,'ECOSISTEMA HÍBRIDO OFFLINE-FIRST')
c.setFont('Arial',11); c.setFillColor(black)
c.drawString(145,377,'ASIGNATURA:'); c.drawString(270,377,'Programación Web I')
c.drawString(145,348,'ESTUDIANTE:'); c.drawString(270,348,'Sergio Villarrubia Arduz')
c.drawString(145,319,'DOCENTE:')
c.setStrokeColor(HexColor('#8b99a8')); c.rect(270,313,190,20,fill=0,stroke=1)
c.acroForm.textfield(name='docente',tooltip='Nombre del docente',x=270,y=313,width=190,height=20,borderWidth=1,borderColor=HexColor('#8b99a8'),fillColor=white,textColor=black,fontName='Helvetica',fontSize=9,maxlen=100)
c.drawString(145,290,'INTEGRANTES:')
c.rect(270,284,190,20,fill=0,stroke=1)
c.acroForm.textfield(name='integrantes',tooltip='Integrantes si corresponde',x=270,y=284,width=190,height=20,borderWidth=1,borderColor=HexColor('#8b99a8'),fillColor=white,textColor=black,fontName='Helvetica',fontSize=9,maxlen=150)
c.setFont('ArialBold',11); c.drawCentredString(W/2,125,'TARIJA, DICIEMBRE 2026')
c.setFont('Arial',9); c.setFillColor(HexColor('#5c6670')); c.drawCentredString(W/2,98,'Completar los campos pendientes antes de entregar')
c.showPage()

y=head('1. Adaptación al dominio',2)
y=para('La entidad principal elegida es <b>Animal</b>, que representa una ficha del inventario ganadero. La aplicación Flutter consulta y guarda primero los datos en Drift/SQLite. La API ASP.NET Core intercambia registros con PostgreSQL, incluyendo fincas, responsables, asignaciones, animales, eventos reproductivos y movimientos. Los UUID se generan localmente y la fecha de actualización se intercambia como milisegundos UTC.',y)
y=label('Implementación de la entidad y la sincronización',y-1)
y=para('En Dart, <b>Animal</b> contiene idAnimal, idFincaActual, codigoInterno, nombre, sexo y categoría, además de los metadatos heredados de RegistroSincronizable. En el backend, el esquema relacional guarda la ficha en <b>sync_animales</b>; SyncRelacional.cs define los campos que se intercambian para animales y sus relaciones.',y)
y=para('Las capturas de los modelos Dart y C# y de la representación relacional utilizada por la API se presentan en las páginas siguientes.',y,small)
y=label('Repositorio del proyecto',y-4)
c.setFillColor(blue); c.setFont('Arial',9.5); c.drawString(L,y,'github.com/SergioArduz/inventario_sanidad_anaderia'); c.linkURL('https://github.com/SergioArduz/inventario_sanidad_anaderia', (L,y-3,W-R,y+12),relative=0); c.setFillColor(black); y-=25
y=para('Verificar antes de entregar que el repositorio sea accesible y que incluya los cambios del backend y del cliente.',y,small)
y=label('Enlace al video de demostración',y-8)
c.setStrokeColor(HexColor('#8b99a8')); c.rect(L,y-28,width,25,fill=0,stroke=1)
c.acroForm.textfield(name='enlace_video',tooltip='Pegar enlace público al video',x=L,y=y-28,width=width,height=25,borderWidth=1,borderColor=HexColor('#8b99a8'),fillColor=white,textColor=black,fontName='Helvetica',fontSize=9,maxlen=250)
y-=46
y=para('Campo editable: pegar el enlace de Google Drive y comprobar que tenga acceso público de lector. El video completo debe durar como máximo tres minutos.',y,small)
c.showPage()

y=head('Modelos de la aplicación: Dart',3)
y=para('La clase Animal representa la ficha local y hereda los metadatos de RegistroSincronizable. La captura muestra sus identificadores, atributos y constructor en el código del proyecto.',y)
imagefit(tmp/'modelo_dart_recorte.png',L,y,width,470)
c.setFont('Arial',9); c.drawCentredString(W/2,y-482,'Figura 1. Modelo Animal en modelos_ganaderos.dart')
c.showPage()

y=head('Modelos y sincronización en C#',4)
y=para('AnimalSyncDto y AnimalCentral son modelos de la ruta anterior de sincronización de animales. Se incluyen como referencia del backend; la prueba utiliza el flujo relacional descrito debajo.',y,small)
imagefit(tmp/'modelo_cs_recorte.png',L,y,width,220)
c.setFont('Arial',8); c.drawCentredString(W/2,y-228,'Figura 2. Modelos C# en backend/Sync.cs')
y-=250
y=para('En el flujo relacional empleado en la actividad, SyncRelacional.cs define las tablas y columnas intercambiadas, incluidos animales y sus relaciones. PostgreSQL almacena los animales en sync_animales.',y,small)
imagefit(tmp/'modelo_relacional_recorte.png',L,y,width,220)
c.setFont('Arial',8); c.drawCentredString(W/2,y-228,'Figura 3. Tablas y columnas de la sincronización relacional')
c.showPage()

y=head('2. Supervivencia offline',5)
y=para('Con la API apagada se registraron DEMO01 y DEMO02 en Android; DEMO01 se editó a «Luna Editada». Ambos se mostraron pendientes. La aplicación se cerró completamente y, al abrirla otra vez, se observaron los dos registros y la edición conservada.',y)
y=para('<b>Resultado observado:</b> los datos persistieron en SQLite y continuaron en estado pendiente. La captura posterior corresponde a la misma demostración visible.',y)
top=y-5
imagefit(demo/'antes_cerrar.png',L,top,195,410)
imagefit(demo/'despues_reabrir.png',L+205,top,195,410)
c.setFont('Arial',9); c.drawCentredString(L+97,top-421,'Antes de cerrar'); c.drawCentredString(L+302,top-421,'Después de reabrir')
c.showPage()

y=head('3. Convergencia PUSH/PULL',6)
y=para('Se iniciaron la API y PostgreSQL temporales. Desde la aplicación Android se pulsó «Sincronizar animales»; las fichas DEMO01 y DEMO02 pasaron al estado sincronizado. La consulta central posterior mostró los dos códigos y nombres.',y)
top=y-2
imagefit(demo/'sincronizados.png',L,top,155,350)
c.setFont('ArialBold',9.5); c.drawString(L+175,top-18,'Consulta en PostgreSQL')
table(['Código','Nombre'],[['DEMO01','Luna Editada'],['DEMO02','Estrella']],L+175,top-30,[80,140],26)
p=Paragraph('Transcripción de <b>postgresql.csv</b>, exportado desde la base de prueba después de sincronizar.',small); _,h=p.wrap(220,180); p.drawOn(c,L+175,top-135-h)
y=top-380
y=para('La aplicación envía un lote mediante PUSH y aplica la instantánea devuelta por la API. La descarga de una versión central más reciente también se comprobó en la prueba automatizada de conflicto descrita en la sección 5.',y,small)
c.showPage()

y=head('4. Idempotencia desde Swagger',7)
y=para('En Swagger se ejecutó GET /api/sync/relacional/pull y se copió la respuesta completa al cuerpo de POST /api/sync/relacional/push. El mismo lote se envió dos veces; ambas respuestas fueron HTTP 200. Después se consultó PostgreSQL para contar las filas por UUID.',y)
y=label('Resultado de la consulta posterior',y-6)
rows=list(csv.DictReader((demo/'idempotencia_postgresql.csv').open(encoding='utf-8-sig')))
table(['Código','UUID','Cantidad'],[[r['codigo_interno'],r['id'],r['cantidad']] for r in rows],L,y,[74,283,45],28)
y-=110
y=para('<b>Resultado observado:</b> una fila por UUID. La evidencia anterior es una consulta guardada desde PostgreSQL; no se conservó una captura de Swagger de esos envíos. Agregar una captura o mostrar los dos envíos en el video.',y)
c.showPage()

y=head('5. Conflicto LWW y borrado lógico',8)
y=para('Esta sección corresponde a una <b>ejecución automatizada separada</b> en el emulador Android 17 contra una API y PostgreSQL temporales. La prueba editó una ficha localmente y envió al servidor una versión del mismo registro con una fecha posterior. Al sincronizar, se verificó que la aplicación mostrara «Versión central ganadora».',y)
y=para('Después, la prueba marcó la ficha como eliminada en el servidor con una marca mayor. La consulta local dejó de devolverla y se comprobó que los dos movimientos iniciales del conjunto de prueba seguían presentes.',y)
y=label('Extracto del registro de ejecución',y-5)
c.setFillColor(HexColor('#f0f3f6')); c.roundRect(L,y-67,width,67,4,fill=1,stroke=0); c.setFillColor(black)
c.setFont('Arial',9); c.drawString(L+10,y-20,'EVIDENCIA 4: LWW central y borrado lógico propagados;')
c.drawString(L+10,y-35,'historial conservado.'); c.drawString(L+10,y-52,'00:10 +1: All tests passed!')
y-=88
y=para('La exportación animales_postgresql.csv del mismo ensayo contiene la fila «Versión central ganadora» con is_deleted = true. Esta ejecución automatizada no es una grabación de la interfaz; para el video, mostrar los cambios y la sincronización en Android y pgAdmin.',y,small)
y=label('Alcance de la prueba',y-4)
y=para('Los escenarios visibles y la prueba automatizada usaron conjuntos de datos diferentes. Las atenciones, ordeños y evidencias se validan localmente, pero no se sincronizan entre dispositivos. El reenvío con marcas iguales conserva la versión central y un cambio local distinto puede quedar pendiente.',y,small)
c.showPage()

y=head('6. Aporte y reflexión individual',9)
y=para('Completar con las tareas realizadas personalmente y el aprendizaje técnico obtenido. No atribuir trabajo que no corresponda. La consigna solicita aproximadamente cinco líneas.',y)
c.setStrokeColor(HexColor('#8b99a8')); c.rect(L,y-180,width,170,fill=0,stroke=1)
c.acroForm.textfield(name='aporte_individual',tooltip='Completar aporte y reflexión individual',x=L,y=y-180,width=width,height=170,borderWidth=1,borderColor=HexColor('#8b99a8'),fillColor=white,textColor=black,fontName='Helvetica',fontSize=10,fieldFlags='multiline',maxlen=1200)
y-=200
y=label('Comprobaciones antes de entregar',y)
for text in [
 'Completar docente, integrantes si corresponde y aporte individual.',
 'Insertar el enlace al video y comprobar que permita acceso público de lectura.',
 'Verificar que el repositorio incluya los cambios de backend y Flutter.',
 'Confirmar que el video muestre la API, PostgreSQL y los cuatro escenarios.',
]: y=para('• '+text,y,small)
c.save()

pdf=PdfReader(str(out)); print('PAGES',len(pdf.pages)); print('FIELDS',list((pdf.get_fields() or {}).keys()))
doc=pdfium.PdfDocument(str(out)); thumbs=[]
for i in range(len(doc)):
 page=doc[i]; img=page.render(scale=1.1).to_pil().convert('RGB'); img.save(tmp/f'pagina_{i+1}.png'); img.thumbnail((306,396)); thumbs.append(img)
sheet=Image.new('RGB',(3*326,((len(thumbs)+2)//3)*426),'#dddddd'); d=ImageDraw.Draw(sheet)
for i,img in enumerate(thumbs):
 x=(i%3)*326+10; y=(i//3)*426+20; sheet.paste(img,(x,y)); d.text((x,y-16),f'Página {i+1}',fill='black')
sheet.save(tmp/'contacto.png')
print('OUTPUT',out)
