from reportlab.lib import colors
from reportlab.lib.enums import TA_CENTER
from reportlab.lib.pagesizes import A4
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import cm
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, KeepTogether, Image
from pathlib import Path

out = Path(__file__).parent / 'ControlErrores_Flutter_informe_actualizado.pdf'
doc = SimpleDocTemplate(str(out), pagesize=A4, leftMargin=2*cm, rightMargin=2*cm, topMargin=1.8*cm, bottomMargin=1.7*cm)
styles = getSampleStyleSheet()
styles.add(ParagraphStyle(name='TituloInforme', fontName='Times-Bold', fontSize=18, leading=22, alignment=TA_CENTER, spaceAfter=14))
styles.add(ParagraphStyle(name='SeccionInforme', fontName='Times-Bold', fontSize=13, leading=16, spaceBefore=10, spaceAfter=6, keepWithNext=True))
styles.add(ParagraphStyle(name='TextoInforme', fontName='Times-Roman', fontSize=10.5, leading=14, spaceAfter=7))
styles.add(ParagraphStyle(name='CeldaInforme', fontName='Times-Roman', fontSize=8.5, leading=11))
styles.add(ParagraphStyle(name='AvisoInforme', fontName='Times-Bold', fontSize=10, leading=14, textColor=colors.HexColor('#974b16'), spaceAfter=8))
P=lambda s: Paragraph(s, styles['TextoInforme'])
H=lambda s: Paragraph(s, styles['SeccionInforme'])
C=lambda s: Paragraph(s, styles['CeldaInforme'])
story=[]
story += [Spacer(1,2*cm), Paragraph('Informe técnico: control de errores, isolates y flujos reactivos', styles['TituloInforme']),
 P('<b>Asignatura:</b> Aplicaciones Móviles I (SIS-0180)'), P('<b>Proyecto:</b> Inventario y sanidad ganadera - AgroSync Tarija'),
 P('<b>Integrantes:</b> [Completar nombres del equipo]'), P('<b>Fecha:</b> [Completar fecha de entrega]'),
 P('<b>Repositorio:</b> <link href="https://github.com/SergioArduz/inventario_sanidad_anaderia">github.com/SergioArduz/inventario_sanidad_anaderia</link>'),
 P('<b>Rama / commits de entrega:</b> [Completar enlace tras subir los cambios]'), Spacer(1,0.5*cm),
 Paragraph('BORRADOR: faltan los integrantes, la fecha, el enlace a la rama y la captura de consola al salir.', styles['AvisoInforme']),
 P('Este documento diferencia las observaciones del código y las pruebas automatizadas de las mediciones que requieren evidencia en un dispositivo.'), PageBreak()]
story += [H('1. Objetivo y alcance'), P('Evaluar los riesgos de asincronía y estabilidad de la aplicación Flutter, implementar una simulación de procesamiento masivo con aislamiento de CPU y flujo reactivo, y comprobar el tratamiento de errores. La simulación utiliza datos ficticios en memoria; no inserta animales en la base de datos real.'),
 H('2. Auditoría de riesgos'), P('La auditoría se basó en una revisión estática del código. Los impactos de rendimiento de la tabla son riesgos potenciales y requieren medición; no se registraron tiempos ni bloqueos para estos puntos.' )]
rows=[['Ubicación y riesgo','Posible consecuencia','Control y mejora propuesta'],
['active_recall_view_model.dart:115-141. Varias consultas secuenciales y una consulta de atenciones por animal.','El tiempo de espera puede aumentar al crecer el inventario.','Ya usa await y estado de carga. Consultar por fecha en una sola operación o en bloques y medir.'],
['animales_view_model.dart:249-259. Cada emisión transforma la lista completa y busca elementos.','Las emisiones frecuentes con listas grandes pueden provocar trabajo repetido y pausas en el hilo de interfaz.','La vista usa ListView.builder. Medir, reducir emisiones y evaluar paginación si es necesario.'],
['detalle_animal_view_model.dart:121-164. El historial se consulta al abrir la ficha.','Cambios posteriores pueden no aparecer mientras la ficha permanece abierta.','El listado principal sí es reactivo. Añadir recarga o flujos al detalle cuando sea necesario.'],
['active_recall_view_model.dart:183 y detalle_animal_view_model.dart:166. catch (_) muestra mensajes genéricos.','Es más difícil identificar la causa de un fallo de persistencia u otro error.','Se muestra un error al usuario. Registrar información diagnóstica y distinguir errores conocidos.']]
t=Table([[C(x) for x in row] for row in rows], colWidths=[5.5*cm,4.1*cm,6.2*cm], repeatRows=1, hAlign='LEFT')
t.setStyle(TableStyle([('BACKGROUND',(0,0),(-1,0),colors.HexColor('#dce7df')),('GRID',(0,0),(-1,-1),0.4,colors.HexColor('#aab5ac')),('VALIGN',(0,0),(-1,-1),'TOP'),('TOPPADDING',(0,0),(-1,-1),6),('BOTTOMPADDING',(0,0),(-1,-1),6)]))
story += [t, PageBreak(), H('3. Implementación'),
 P('<b>Flujo reactivo del inventario.</b> El repositorio utiliza watch() de Drift y entrega un Stream de animales al ViewModel. La pantalla observa el estado y muestra un contador derivado de la misma lista, filtrada por búsqueda y animales activos. La lista puede actualizarse ante cambios de Drift sin pulsar «Actualizar».'),
 P('<b>Simulación de lotes.</b> La pantalla independiente genera 3.000 registros con compute en plataformas nativas. La función de cálculo valida los datos y calcula un peso promedio; cada centésimo registro se genera inválido. El resultado previsto son 2.970 registros válidos y 30 descartados. El servicio emite los válidos en bloques de 100 mediante un Stream y pausas de 110 ms. La lista, el contador y la barra reflejan el avance.'),
 P('<b>Alcance de E/S.</b> Los bloques se incorporan a un servicio en memoria, alternativa admitida por la actividad. No hay inserción masiva en Drift ni persistencia de datos simulados. Las pausas hacen visible el progreso; no demuestran, por sí solas, rendimiento de almacenamiento.'),
 P('<b>Control de errores y ciclo de vida.</b> Un botón provoca un TimeoutException simulado y muestra un aviso con reintento simulado. No existe comunicación real con un servidor en esta prueba. Los registros inválidos se excluyen y se contabilizan. Al cerrar la pantalla se cierra el flujo y se deja de incorporar bloques; el cálculo ya iniciado puede finalizar sin publicar su resultado.'),
 H('4. Resultados de pruebas'),
 P('Se ejecutaron los archivos test/simulacion_lotes_test.dart, test/pantalla_animales_test.dart y test/animales_stream_drift_test.dart: <b>11 pruebas aprobadas</b>. Las pruebas incluyen timeout y reintento, validación, emisión por bloques, cierre durante el cálculo y durante la incorporación, y actualización reactiva de la lista. El análisis estático con flutter analyze --no-pub terminó sin problemas.'),
 P('En un emulador Android x86-64 (API 37), en modo profile, DevTools mostró 50 FPS de promedio y varios cuadros marcados como jank por encima de la referencia de 60 FPS. En segmentos de la gráfica se observan picos que superan 27 ms. Esta ejecución no demuestra 60 FPS estables. El gráfico describe una medición del emulador y no establece por sí solo la causa de los cuadros lentos.'), PageBreak(),
 H('5. Evidencias de ejecución'),
 P('Las capturas muestran el avance, el resultado del lote y el control simulado de timeout. Los gráficos presentan segmentos de la medición en Flutter DevTools durante la prueba en modo profile.'),
 Table([[Image(str(out.parent/'01_progreso.png'),width=5.5*cm,height=12.22*cm),Image(str(out.parent/'02_timeout_y_resultado.png'),width=5.5*cm,height=12.22*cm)]],colWidths=[7.8*cm,7.8*cm],style=TableStyle([('VALIGN',(0,0),(-1,-1),'TOP'),('ALIGN',(0,0),(-1,-1),'CENTER')])),
 P('Figuras 1 y 2. Procesamiento progresivo; timeout simulado con reintento y resultado: 2.970 válidos y 30 descartados.'), PageBreak(),
 H('5.1 Medición en Flutter DevTools'),
 P('Emulador Android API 37, x86-64; compilación profile; motor Impeller. Las tres imágenes muestran tramos distintos de la gráfica pausada. El indicador visible muestra 50 FPS promedio; varias barras rojas sobrepasan la referencia de 60 FPS y algunos picos superan 27 ms.'),
 Image(str(out.parent/'03_devtools_52_79.png'),width=16*cm,height=3.37*cm), P('Figura 3. Cuadros 52 a 79: se observan varios cuadros lentos.'),
 Image(str(out.parent/'04_devtools_80_99.png'),width=16*cm,height=3.29*cm), P('Figura 4. Cuadros 80 a 99: aparecen picos y, después, varios cuadros más cortos.'),
 Image(str(out.parent/'05_devtools_101_120.png'),width=16*cm,height=3.36*cm), P('Figura 5. Cuadros 101 a 120: se observan nuevos cuadros lentos.'),
 P('Pendiente: captura de la consola tras salir de la pantalla durante el procesamiento; registrar el intervalo observado.'),
 P('Los resultados automatizados se conservan en output/evidencias_actividad06/pruebas_flutter.txt y analisis_flutter.txt. Complementan las capturas, pero no sustituyen una medición de frames ni una observación manual de la interfaz.'),
 PageBreak(), H('6. Análisis crítico'),
 P('El uso de async/await permite esperar operaciones asíncronas, pero no traslada automáticamente un cálculo intensivo fuera del isolate principal. Si la generación y validación se hicieran directamente en ese isolate y consumieran suficiente tiempo, podrían retrasar la atención de eventos y la producción de cuadros. La magnitud del efecto depende de la carga y del dispositivo; no se ha ejecutado una comparación sin isolate en este trabajo.'),
 P('La implementación envía el cálculo a compute en plataformas nativas y mantiene en el isolate principal la publicación progresiva y la presentación de los resultados. DevTools mostró 50 FPS de promedio y varios cuadros lentos en esta ejecución: aislar el cálculo no garantizó 60 FPS estables. La transferencia de resultados, la copia de listas, la reconstrucción de la vista y el propio emulador son posibles factores que requieren medición adicional; el gráfico no permite identificar la causa por sí solo. Falta repetir la prueba y medir el desplazamiento en un dispositivo físico.'),
 P('Los tres controles tienen resultados automatizados favorables dentro de su alcance. El timeout y su reintento son simulados: prueban el estado y la respuesta visual, pero no las condiciones de una red real ni la recuperación de un servidor. La prueba de datos inválidos confirma su descarte y conteo para los valores generados. Las pruebas de cierre comprueban que las tareas evaluadas no produzcan una excepción observable tras desmontar la pantalla; no constituyen una prueba exhaustiva de ausencia de fugas de memoria.'),
 P('Para un despliegue en dispositivos Android económicos de Tarija sería conveniente perfilar en teléfonos físicos con inventarios y archivos de tamaño representativo, revisar el uso de memoria y batería, limitar copias y emisiones, y realizar pruebas prolongadas de navegación y cancelación. Una futura sincronización real necesitaría controlar desconexiones, reintentos y datos pendientes sin comprometer los registros locales. La inserción masiva persistente debe evaluarse aparte, porque esta demostración emplea un flujo en memoria.'),
 H('7. Pendientes antes de entregar'),
 P('Completar integrantes y fecha; subir los cambios y añadir el enlace directo a la rama o commits; obtener la captura de consola al salir durante el proceso; repetir la medición en un teléfono físico si está disponible y guardar el PDF con el nombre solicitado por el docente.'),
 P('<b>Fuentes:</b> Actividad 6, secciones 3, 5 y 6; código del proyecto y registros de pruebas locales.')]
def footer(canvas, doc):
    canvas.setFont('Times-Roman', 9)
    canvas.drawRightString(A4[0]-2*cm, 1*cm, f'{doc.page}')
doc.build(story, onFirstPage=footer, onLaterPages=footer)
print(out)
