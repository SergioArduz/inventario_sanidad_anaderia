class TarjetaFuente {
  const TarjetaFuente({
    required this.id,
    required this.categoria,
    required this.pregunta,
    required this.respuesta,
    required this.distractores,
    required this.fuente,
  });
  final String id, categoria, pregunta, respuesta, fuente;
  final List<String> distractores;
}

const tarjetasProtocolo = <TarjetaFuente>[
  TarjetaFuente(
    id: 's1',
    categoria: 'Sanidad',
    pregunta: '¿A quién consultas antes de aplicar un medicamento?',
    respuesta: 'A un veterinario',
    distractores: ['A un comprador de leche', 'A un transportista'],
    fuente: 'Por validar con veterinario / SENASAG',
  ),
  TarjetaFuente(
    id: 's2',
    categoria: 'Sanidad',
    pregunta:
        'Si un animal presenta señales de enfermedad, ¿qué conviene hacer?',
    respuesta: 'Consultar al veterinario y registrar lo observado',
    distractores: ['Ignorar los cambios', 'Borrar sus registros'],
    fuente: 'Por validar con veterinario / SENASAG',
  ),
  TarjetaFuente(
    id: 's3',
    categoria: 'Sanidad',
    pregunta: '¿Dónde se anotan las atenciones realizadas a un animal?',
    respuesta: 'En su historial sanitario',
    distractores: [
      'En el registro de ordeños de otra vaca',
      'Solo en la memoria',
    ],
    fuente: 'Contexto del proyecto, RF-03',
  ),
  TarjetaFuente(
    id: 'r1',
    categoria: 'Reproducción',
    pregunta: '¿Cómo se debe presentar una fecha probable de parto?',
    respuesta: 'Como una fecha estimada',
    distractores: ['Como un parto confirmado', 'Como una fecha de venta'],
    fuente: 'Contexto del proyecto, RF-05',
  ),
  TarjetaFuente(
    id: 'r2',
    categoria: 'Reproducción',
    pregunta: '¿Con qué animal se relaciona el registro de una cría?',
    respuesta: 'Con su madre mediante el parto registrado',
    distractores: [
      'Con cualquier animal sin comprobar',
      'Con el comprador de leche',
    ],
    fuente: 'Contexto del proyecto, RF-05',
  ),
  TarjetaFuente(
    id: 'r3',
    categoria: 'Reproducción',
    pregunta: '¿Qué conviene registrar después de un parto?',
    respuesta: 'El evento y las crías correspondientes',
    distractores: ['Solo el nombre de la finca', 'Una venta que no ocurrió'],
    fuente: 'Contexto del proyecto, RF-05',
  ),
  TarjetaFuente(
    id: 'o1',
    categoria: 'Ordeño e higiene',
    pregunta: '¿Qué dato permite comparar la producción individual?',
    respuesta: 'Los litros registrados por vaca y fecha',
    distractores: ['Solo el nombre de la finca', 'La cantidad de aretes'],
    fuente: 'Contexto del proyecto, RF-06',
  ),
  TarjetaFuente(
    id: 'o2',
    categoria: 'Ordeño e higiene',
    pregunta: '¿Qué información acompaña un registro de ordeño?',
    respuesta: 'Vaca, fecha, turno y litros',
    distractores: ['Solo el color del animal', 'Una fecha de venta inventada'],
    fuente: 'Contexto del proyecto, entidad Ordeno',
  ),
  TarjetaFuente(
    id: 'o3',
    categoria: 'Ordeño e higiene',
    pregunta:
        'Antes de ordeñar, ¿qué se debe revisar con el veterinario o asesor?',
    respuesta: 'Las prácticas de higiene apropiadas para la finca',
    distractores: ['Cómo borrar el historial', 'El precio de un arete'],
    fuente: 'Por validar con veterinario / SENASAG',
  ),
  TarjetaFuente(
    id: 'i1',
    categoria: 'Registro e inventario',
    pregunta: '¿Qué identifica de forma única a un animal en la aplicación?',
    respuesta: 'Su código interno',
    distractores: ['El nombre de la finca', 'El turno de ordeño'],
    fuente: 'Contexto del proyecto, RF-01',
  ),
  TarjetaFuente(
    id: 'i2',
    categoria: 'Registro e inventario',
    pregunta: '¿Cómo se registra la salida de un animal por venta?',
    respuesta: 'Mediante un movimiento de venta',
    distractores: ['Borrando todo su historial', 'Cambiando su nombre'],
    fuente: 'Contexto del proyecto, RF-02',
  ),
  TarjetaFuente(
    id: 'i3',
    categoria: 'Registro e inventario',
    pregunta: 'Si no hay internet, ¿dónde se guardan primero los registros?',
    respuesta: 'En el dispositivo',
    distractores: [
      'Solo en un servidor remoto',
      'Solo en un mensaje de WhatsApp',
    ],
    fuente: 'Contexto del proyecto, RNF-01',
  ),
];
