# Project Forge - el guion completo (español)

Generado por tools/export_script.py --locale es a partir de content/*.json con la capa de traducción localization/content/es/ - no editar a mano.

Un juego de detectives de turno de noche en una nave arca, en tres turnos (unos cuarenta minutos). El jugador es un auditor de registros: caminar, leer y ordenar pruebas en un tablero del caso es gratis; confirmar un hallazgo gasta una de un número limitado de acciones y hace avanzar el turno. Cada turno termina cuando el jugador presenta una conclusión; ningún turno dice si era correcta. Tras el tercero, el juego hace una pregunta final con cuatro respuestas, y el final depende de la respuesta y de cuántas de las tres conclusiones presentadas eran verdaderas. Personajes: el auditor (el jugador, sin nombre); Mara Vale (ella), trabajadora de carga de la Bahía C; I. Ilyan, supervisor de la bahía (solo se le oye en una grabación); Dr Sofi Rask (pronombre neutro en inglés: they/them), la persona científica del anillo de cultivo; Ester Holm (ella), archivera del bloque de contención; Adeyemi, supervisión de los turnos siguientes; DV-4, un sujeto retenido en el pasillo de contención; el Mando, la autoridad por encima de todos.


---

## Turno 1 - Bahía de carga C — Precinto violado

**La pregunta de este turno:** ¿Quién causó la violación del precinto, y por qué los registros apuntan a Mara Vale?

**Acciones:** 7 acciones que hacen avanzar el tiempo.

### Instrucciones (Ilyan, supervisor de la bahía, grabado)

> Turno de noche, Bahía C. Desde las veintitrés horas no estoy en planta, así que esto te llega grabado: verifica el precinto C-17, concilia BIO-6 con el manifiesto, confirma el Carril 2. Lo que ya lleva contrafirma ya está conciliado: no lo reabras. Registra solo lo que puedas probar. El Mando quiere la bahía despejada antes del ciclo de despertar.

### Cómo funciona el turno (página propia, tras las instrucciones)

> Caminar, leer y el tablero del caso no cuestan nada. Todo lo marcado CONFIRMAR gasta una de las 7 acciones de esta noche. Presenta tu informe desde el tablero del caso (B). Antes de presentarlo, queda sitio para una cosa que nadie te pidió.

### Tareas en el HUD

- Verificar el precinto C-17
- Conciliar el contenedor BIO-6
- Confirmar el carril de traslado

### Qué puede hacer el jugador

Cada entrada es un objeto o una persona de la sala. Las entradas *confirmar* gastan una acción y hacen avanzar el reloj del turno; las de *leer* son gratis. Las condiciones dicen qué debe haber ocurrido antes.

#### seal_c17 (objeto, confirmar - el tiempo avanza)

*se cierra al tener: seal_logged, report_only*

Pregunta: "¿Registrar el estado del precinto C-17 y la cubierta detrás?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Franja exterior sobre la marca de peligro, una sola pasada, sin corte. En la cubierta: una línea de fusión recta de la cuna 2-4 a la esclusa de traslado, y un solo rastro de botas que entra y sale por la jaula. La franja se puso después de que la cuna quedara vacía. Nada aquí dice quién la puso.

*Prueba archivada:* **Precinto C-17, rehecho después** (de Precinto C-17)

> La franja exterior pasa por encima de la marca de peligro interior en vez de por debajo, una sola pasada en caliente de esquina a esquina, sin corte y sin despegue. Dentro, una línea de fusión sale de la cuna 2-4 y llega a la esclusa de traslado en un único arrastre recto, sin ningún giro ni marcas de ruedas a los lados. Un solo rastro de botas cruza esa línea desde la jaula exterior, se detiene en la cuna vacía y vuelve a salir por la jaula.

#### cargo_terminal (terminal, confirmar - el tiempo avanza)

*requiere: seal_logged; se cierra al tener: manifest_checked, report_only*

Pregunta: "¿Aceptar la línea de traslado de BIO-6 en tu bitácora del turno?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> MANIFIESTO BIO-6 · SUBLOTE 6-C · ORIG-ACC VG-0031 | 23:10 RETENCIÓN | 23:12 TRASLADO | CLASE K-BLACK | OPERADOR — | CONTRAFIRMA I. ILYAN. Un sublote es una parte de un lote; ORIG-ACC indica el número de entrada con que el lote se archivó por primera vez. La línea de traslado está impresa sobre la tinta de la contrafirma, no debajo. El sello está en la bandeja abierta, junto a un recibo de traslado de plazas para tres números criogénicos con su propio apellido. En su tarjeta de clases de anulación, K-BLACK está tachada y nunca se sustituyó.

*Prueba archivada:* **Contrafirma bajo la línea de traslado** (de Terminal de carga)

> BIO-6 figura en RETENCIÓN desde las 23:10 y en TRASLADO desde las 23:12, clase K-BLACK. El campo de operador está en blanco, no oculto: nunca se escribió nada en él. La contrafirma del supervisor, debajo, es un sello de goma, y la línea de traslado impresa pasa por encima de la tinta, así que el nombre de I. Ilyan estaba en la hoja antes que el traslado. En su tarjeta de clases de anulación, pegada encima, cuatro clases llevan una extensión de mesa de su puño y letra; la de K-BLACK está tachada y nunca se sustituyó, así que ninguna tarjeta de su mesa puede autorizar un traslado K-BLACK.

#### cargo_terminal (terminal, confirmar - el tiempo avanza)

*requiere: audit_recovered; se cierra al tener: side_channel_spent, receipt_pulled, report_only*

Pregunta: "¿Sacar el recibo de traslado de plazas de la bandeja de Ilyan?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> TRASLADO DE PLAZAS 88-C · tres números criogénicos, apellido ILYAN · pila general a nivel de despertar protegido · APROBADO, cadena del Mando · sin cargo registrado. Fechado la misma semana en que se tachó la extensión K-BLACK de su tarjeta. Tres plazas: su esposa y sus dos hijos. Nada en él es irregular. Eso es lo que costó su silencio. Lo vuelves a dejar en el mismo ángulo en que estaba.

*Prueba archivada:* **Tres plazas mejoradas, gratis** (de Terminal de carga)

> La esposa y los dos hijos de Ilyan pasaron de la pila general de hibernación al nivel de despertar protegido con una aprobación de la cadena del Mando que no registró ningún cargo, fechada la misma semana en que se tachó la extensión K-BLACK de su tarjeta. Nada en el recibo es irregular. Eso es lo que costó su silencio.

#### mara (diálogo, confirmar - el tiempo avanza)

*requiere: manifest_checked; se cierra al tener: mara_questioned, report_only*

Pregunta: "¿Preguntar a Mara por las huellas de botas dentro del C-17?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Está sentada en la cubierta, con la espalda contra el marco de la jaula, donde te ponen cuando quieren que se te vea. Entró a las 23:18, dice, cuando la cuna ya estaba vacía, y no salió con las manos vacías. Lo que se llevó no lo va a nombrar: es todo lo que tiene su cuadrilla, y en cuanto se pone por escrito les pertenece a ellos y deja de existir.

#### mara (diálogo, confirmar - el tiempo avanza)

*requiere: audit_recovered; se cierra al tener: side_channel_spent, mara_lingered, report_only*

Pregunta: "¿Quedarte con Mara mientras la bahía está cerrada?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Le habla más al marco de la jaula que a ti. Cuatro órdenes de parada firmadas desde su traslado; dos de ellas de turnos que, según su registro de literas, pasó durmiendo, porque una firma cierra una parada y una audiencia reúne a toda la tripulación en una sala con el Mando. Le preguntas por qué siguen firmando. Te mira como mirarías a alguien que te preguntara por qué la cubierta es de metal.

*Prueba archivada:* **Cuatro firmas, dos coartadas** (de Mara Vale)

> Mara ha firmado cuatro órdenes de parada desde su traslado. En dos de ellas, el registro de literas la sitúa fuera de turno y dormida. Una firma cierra una parada el mismo día en que se escribe; una audiencia deja sin servicio a toda la tripulación durante una rotación y reúne todas las credenciales modificadas en una sala con el Mando. La tripulación firma. Sale más barato, y en el pasillo todos saben contar.

#### surveillance_station (imagen, confirmar - el tiempo avanza)

*requiere: mara_questioned; se cierra al tener: camera_checked, report_only*

Pregunta: "¿Archivar la imagen fija de las 23:14 del Carril 2?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> IMAGEN FIJA 23:14:02 · CARRIL 2 · integridad del fotograma verificada. Cuna 2-4 vacía, abrazaderas abiertas, esclusa del carril cerrada. Mara Vale en el pasillo, más allá de la línea de delimitación, con una carretilla; la jaula entre ella y la cuna, cerrada.

*Prueba archivada:* **Cuna 2-4, vacía a las 23:14** (de Monitor CCTV)

> Imagen fija 23:14:02, Carril 2, integridad del fotograma verificada. La cuna 2-4 está vacía y sus abrazaderas de retención están abiertas; la esclusa del carril, detrás, está cerrada. Mara Vale está en el pasillo, al otro lado de la línea de delimitación, con una carretilla, y la jaula exterior entre ella y la cuna está cerrada.

#### cargo_terminal (terminal, confirmar - el tiempo avanza)

*requiere: camera_checked; se cierra al tener: audit_recovered, report_only*

Pregunta: "¿Recuperar la caché de autorizaciones protegida?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> CACHÉ DE AUDITORÍA · BAHÍA C | 23:12 alimentación del carril, Carril 2, clave C0-ASH, clase K-BLACK | 23:14 traslado verificado | 23:16 certificado del precinto C-17 reemitido | 23:18 jaula exterior, credencial MV-04 (VALE, M.) | 23:19 incidente SB-17 abierto contra MV-04. El campo de operador que tu manifiesto dejó en blanco está relleno aquí: una clave C0, la del propio Mando.

*Prueba archivada:* **Campo de operador, un nivel arriba** (de Caché de auditoría de la terminal de carga)

> La caché contiene lo que el manifiesto de trabajo dejó en blanco: 23:12, alimentación del carril al Carril 2, clave C0-ASH, clase K-BLACK. Luego 23:14 traslado verificado, 23:18 jaula exterior abierta con la credencial MV-04, 23:19 incidente SB-17 abierto contra MV-04 por pérdida de integridad del precinto en C-17. Tres líneas por encima del incidente, el certificado del precinto C-17 se reemitió a las 23:16. C0 es la serie de claves del propio Mando; ninguna mesa de esta cubierta tiene una.

#### seal_lamp (objeto, gratis)

Pregunta: "Leer la luz verde junto al precinto"

> La luz del marco junto al precinto C-17 está encendida en verde: BAHÍA C · CARRIL 2 · DESPEJADO. A un palmo, el precinto que avala fue cortado y se ha vuelto a tender en una sola franja nueva.

#### report_panel (informe, confirmar - el tiempo avanza)

*requiere: audit_recovered; se cierra al tener: report_submitted*

Pregunta: "¿Cerrar este informe y terminar el turno?"

Confirmación: "PRESENTAR — EL TIEMPO AVANZA — NO SE PUEDE CORREGIR"

> Se cierra el expediente del turno. La Bahía de carga C sigue abierta bajo el incidente SB-17.

### Alarmas durante el turno

**Tras la acción 3 - ACCIÓN 3 — Bahía C en revisión de precinto**

*Subtítulo:* [Sirena ámbar: revisión de precinto declarada en la Bahía C]

MARA:
> Ahí está. Ese tono significa que la bahía se detiene y alguien firma la parada, para que nadie tenga que pasar por una audiencia. Esta la van a querer firmada antes del ciclo de despertar.

**Tras la acción 6 - ACCIÓN 6 — Bahía C cerrada para revisión del incidente**

*Subtítulo:* [Cierre de mamparo: Bahía C cerrada para revisión]

MARA:
> Nos han encerrado con esto. Lo que escribas será la única versión de esta noche que salga de esta bahía, y lo que saqué del C-17 no va a entrar en ella. Escribe lo que hay en la cubierta.

### El tablero del caso

Casillas que el jugador llena antes de presentar:

- **¿Quién causó la violación registrada?** - admite Evidence
- **¿En qué orden ocurrió?** - admite Time, Evidence
- **¿Por qué se redactó así el incidente?** - admite Evidence

### Conclusiones del informe (el jugador presenta una)

1. Mara Vale cruzó la jaula hasta el C-17, sacó BIO-6 con un sello de contrafirma olvidado en la bandeja del supervisor y rehízo el precinto tras de sí; el Mando cerró la bahía para contener la pérdida.
2. BIO-6 salió del Carril 2 con alimentación del Mando a las 23:12 y el precinto se recertificó a las 23:16. La violación abierta contra la credencial de Mara a las 23:19 vino después: una tapadera, no una causa.
3. El supervisor Ilyan envió BIO-6 por el Carril 2 en persona a las 23:12 con su propia contrafirma, a cambio de las tres plazas del recibo de su bandeja, y dejó que la violación recayera en la credencial de Mara.

### Tras presentar - INFORME PRESENTADO — TURNO UNO

> Tu informe entra en la cadena del Mando. La Bahía C sigue cerrada y el C-17 conserva la franja de otra persona. BIO-6 entra en la línea fría a las 04:40 como sublote 6-C, clase K-BLACK, destino: Anillo de cultivo B.

MANDO:
> MANDO: Bahía C dentro de la tolerancia del programa. El incidente SB-17 sigue contra la credencial MV-04 pendiente de revisión, con tu informe como material de apoyo.

> MARA: Lo que saqué de ahí no está escrito en ninguna parte, y por eso aún existe. No vengas a buscarlo.

### Tarjeta de cierre - FIN DEL TURNO UNO

> La Bahía C está cerrada y Mara Vale sigue como sujeto del incidente SB-17. La luz verde del precinto dijo lo mismo todo el turno: BAHÍA C · CARRIL 2 · DESPEJADO.


---

## Turno 2 - Anillo de cultivo B — Segundo crecimiento

**La pregunta de este turno:** ¿El programa biológico busca alimentar a la colonia, o sustituir un ecosistema?

**Acciones:** 7 acciones que hacen avanzar el tiempo.

### Instrucciones (Adeyemi, supervisión del anillo, grabado)

> Turno de noche, Anillo de cultivo B, dos semanas después de que subiera el lote de la Bahía C. El Banco A ha vuelto a caer y el comité de raciones quiere una cifra para el ciclo de despertar. Revisa el circuito de suministro, recorre las bandejas del límite, lee los índices. Registra solo lo que puedas probar.

### Cómo funciona el turno (página propia, tras las instrucciones)

> Como antes: solo CONFIRMAR gasta las 7 acciones de esta noche. Antes de presentar, queda sitio para una cosa que nadie te pidió.

### Tareas en el HUD

- Revisar el circuito de suministro
- Inspeccionar las bandejas del límite
- Leer los índices de nutrientes

### Qué puede hacer el jugador

Cada entrada es un objeto o una persona de la sala. Las entradas *confirmar* gastan una acción y hacen avanzar el reloj del turno; las de *leer* son gratis. Las condiciones dicen qué debe haber ocurrido antes.

#### dosing_manifold (objeto, confirmar - el tiempo avanza)

*se cierra al tener: supply_logged, report_only*

Pregunta: "¿Registrar el enrutado del suministro de ambos bancos?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Banco A: dosificado, teñido, dieciocho grados. Banco B: carrete de derivación antes del inyector, agua recuperada en bruto, once grados. La pintura del collarín está intacta. Nadie añadió esto después.

*Prueba archivada:* **Derivación sin dosificar** (de Estación de dosificación)

> El inyector de nutrientes abastece solo al Banco A. El Banco B toma de un carrete de derivación conectado antes del inyector: agua recuperada en bruto, sin tinte, a once grados. El collarín lleva el sello original del fabricante y la pintura sobre la junta está intacta.

#### dosing_manifold (objeto, confirmar - el tiempo avanza)

*requiere: bay_opened; se cierra al tener: side_channel_spent, return_traced, report_only*

Pregunta: "¿Seguir la línea de retorno fría hasta su toma?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> La línea de retorno pasa once metros más allá del empalme de recuperación que indica su rótulo y desemboca en una toma tapada: manómetro instalado, válvula cerrada desde el otro lado. El Mando toma su agua aguas abajo del cultivo, después de que el anillo la haya limpiado. Quien controla el otro lado mide lo que el agua se lleva.

*Prueba archivada:* **Una toma más allá del empalme** (de Estación de dosificación)

> El retorno frío desemboca en una toma cerrada con llave más allá de su empalme rotulado, con manómetro desde el otro lado. Parte del agua del Anillo B sale del circuito solo después de pasar por el segundo crecimiento: la extrae alguien con llaves que el anillo no tiene, midiendo lo que el agua se lleva.

#### boundary_aisle (objeto, confirmar - el tiempo avanza)

*requiere: supply_logged; se cierra al tener: trays_logged, report_only*

Pregunta: "¿Registrar el estado de las bandejas del límite?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> El frente ha avanzado dos filas desde el último turno. En los tacos de resiembra no ha germinado nada. La estera de raíces cruza cubierta seca contra el desagüe y contra el aire. Arriba, el retorno de aire de la cubierta aspira directamente del dosel.

*Prueba archivada:* **Frente de mortandad en avance** (de Pasillo del límite)

> El Banco A muere a lo largo de un borde recto que ha avanzado dos filas de bandejas desde el último turno. Los tallos siguen en pie, pero la médula ha desaparecido. La estera de raíces del Banco B cruza sin interrupción cuarenta centímetros de cubierta seca, y el desagüe cae hacia el otro lado, y el aire tira hacia el otro lado.

#### rask (persona, confirmar - el tiempo avanza)

*requiere: trays_logged; se cierra al tener: rask_questioned, report_only*

Pregunta: "¿Preguntar a Rask qué significa "segundo crecimiento" en el expediente del ensayo?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Rask no levanta la vista. Segundo crecimiento es una palabra forestal, dice. No es lo que hace un campo cuando se recupera. Es lo que queda en pie cuando lo primero ha desaparecido.

*Prueba archivada:* **Una palabra forestal** (de Dr Sofi Rask)

> Rask dice que segundo crecimiento no es un término agronómico. Un campo que se recupera es una recuperación. El segundo crecimiento es lo que queda en pie sobre un terreno cuando lo primero que había ha desaparecido. Todo el expediente del protocolo está escrito con ese vocabulario.

#### rask (diálogo, confirmar - el tiempo avanza)

*requiere: bay_opened; se cierra al tener: side_channel_spent, rask_pressed, report_only*

Pregunta: "¿Quedarte mientras Rask hace la entresaca de la noche?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Rask elimina el tercio más fuerte del Banco B mientras miras y lo registra como mortandad. Cuarta entresaca de este ciclo. Un éxito más lento, dice, es el único que este anillo sobrevive; y escribe la tasa de mortandad de mañana antes de que se cuente la de esta noche. El programa lee las pérdidas como bajo rendimiento y planta más de la línea. Rask no te pide que te vayas. Te pide que no redondees sus cifras hacia arriba.

*Prueba archivada:* **Mortandad, programada de antemano** (de Dr Sofi Rask)

> El libro de entresacas de Rask, guardado dentro de una carpeta de mantenimiento: fechas, pesos húmedos y una tasa de mortandad prevista escrita un día antes de cada fallo registrado. Rask lleva un ciclo entero frenando a mano el segundo crecimiento y archivando el daño como pérdidas por contaminación. El programa lo lee como bajo rendimiento, y responde plantando más de la línea.

#### index_terminal (terminal, confirmar - el tiempo avanza)

*requiere: rask_questioned; se cierra al tener: index_logged, report_only*

Pregunta: "¿Aceptar el ensayo SG-2 en tu bitácora del turno?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Fracción comestible del 4.1 por ciento. Proteína en trazas. La terminal recomienda la terminación. Detrás de la lectura, el riel de nutrientes está intacto y presurizado. Sobre ENSAYO FALLIDO, la cabecera de la pantalla dice ANILLO B · SEGUNDO CRECIMIENTO · EN PLAZO.

*Prueba archivada:* **Ensayo SG-2: ENSAYO FALLIDO** (de Terminal de índices de nutrientes)

> Fracción comestible del 4.1 por ciento frente a un mínimo alimentario del 60 por ciento. Proteína en trazas. Cierre del dosel en nueve días, marcado exceso vegetativo. Viabilidad del banco de semillas competidor del 3 por ciento, marcado lecho estéril. Dispersión de estolones de 2.4 m por ciclo, marcado exceso de contención. Estado: ENSAYO FALLIDO — SE RECOMIENDA TERMINACIÓN.

#### sample_bay (objeto, confirmar - el tiempo avanza)

*requiere: index_logged; se cierra al tener: bay_opened, report_only*

Pregunta: "¿Abrir la bahía de muestras y registrar las etiquetas de la cepa?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Lote de cepa BIO-6, sublote 6-C. Clase de admisión K-BLACK, clave C0-ASH. Las etiquetas se imprimieron doce días antes de que llegara la cepa, y ningún campo es para alimento.

*Prueba archivada:* **Etiquetas impresas antes de la admisión** (de Portaetiquetas de la bahía de muestras)

> Las etiquetas de bandeja de SG-2 salen del lote de impresión 0447-S, fechado doce días antes de que llegara la cepa. Los campos impresos son CIERRE ≤ 10 d, SUPRESIÓN DE COMPETIDORES ≥ 95 por ciento, DISPERSIÓN ≥ 2.0 m, SUSTRATO sin dosificar ≤ 12 °C. No hay campo para masa comestible ni campo para proteína.

#### report_panel (informe, confirmar - el tiempo avanza)

*requiere: bay_opened; se cierra al tener: report_submitted*

Pregunta: "¿Cerrar este informe y terminar el turno?"

Confirmación: "PRESENTAR — EL TIEMPO AVANZA — NO SE PUEDE CORREGIR"

> Se cierra el expediente del turno. El Anillo de cultivo B sigue abierto bajo el incidente HC-9.

### Alarmas durante el turno

**Tras la acción 3 - ACCIÓN 3 — Anillo B en retención de cultivo**

*Subtítulo:* [Sirena ámbar: retención de cultivo declarada en el Anillo B]

RASK:
> Escribe contaminación. La contaminación tiene un procedimiento: esterilizar, arrancar, resembrar, cerrar el expediente. Escribe cualquier otra cosa y el expediente sigue abierto, y el Banco B sigue creciendo.

**Tras la acción 6 - ACCIÓN 6 — Inspección de contaminación declarada**

*Subtítulo:* [Cierre de mamparo: Anillo B cerrado para inspección]

RASK:
> He cultivado esta línea en agua recuperada, en frío, en sustrato muerto, en una bandeja que olvidé conectar durante nueve días. Nunca ha fallado en nada. Algo que no puede fallar no se estaba poniendo a prueba.

### El tablero del caso

Casillas que el jugador llena antes de presentar:

- **¿Para qué es realmente esta cepa?** - admite Evidence
- **¿Cómo se está apoderando del Banco A?** - admite Evidence
- **¿Qué demuestra que era intencionado?** - admite Evidence, Time

### Conclusiones del informe (el jugador presenta una)

1. SG-2 es una cepa de sustitución de ecosistemas ensayada en vivo contra los lechos de alimento, y su fallo de rendimiento es el diseño cumpliendo cada objetivo de desplazamiento impreso.
2. SG-2 es una cepa alimentaria que falló su ensayo, 4.1 por ciento comestible frente a un mínimo de 60, y escapó al Banco A como contaminante que hay que arrancar y resembrar.
3. Dr Sofi Rask saboteó un ensayo alimentario: instaló en persona la derivación sin dosificar del Banco B para que SG-2 suspendiera su ensayo y se arrancara.

### Tras presentar - INFORME PRESENTADO — TURNO DOS

> Tu informe entra en el expediente del Anillo. El Banco A sigue a oscuras. La orden de arranque sale de retención en el ciclo de despertar y la tripulación de la serie MV queda confirmada para el pasillo.

MANDO:
> MANDO: El Anillo de cultivo B sigue dentro de la tolerancia del programa. Tu informe de la Bahía C se ha adjuntado al incidente HC-9 como material de apoyo.

> RASK: Resembrarán el Banco A por la mañana. Vuelve dentro de nueve días y mira por dónde va la línea.

### Tarjeta de cierre - FIN DEL TURNO DOS

> El Anillo B queda registrado y cerrado para inspección. Sobre ENSAYO FALLIDO, la terminal dijo lo mismo todo el turno: ANILLO B · SEGUNDO CRECIMIENTO · EN PLAZO.


---

## Turno 3 - Pasillo de contención — Cepa común

**La pregunta de este turno:** ¿La tripulación modificada y la cepa en contención son dos programas, o uno?

**Acciones:** 7 acciones que hacen avanzar el tiempo.

### Instrucciones (Adeyemi, supervisión del bloque, grabado)

> Adeyemi otra vez: me trasladaron con la cepa. Nueve días después del Anillo B, el segundo crecimiento ha cubierto el Banco A. El Bloque G ya está en retención de Clase 3, así que trabajas el pasillo bajo la retención: libera el bastidor de traslado, coteja las habilitaciones de los cuidadores de esta noche, recorre el pasillo. La tripulación de la serie MV ficha en el ciclo de despertar y quiero el pasillo firmado antes de que lo hagan.

### Cómo funciona el turno (página propia, tras las instrucciones)

> Como antes: solo CONFIRMAR gasta las 7 acciones de esta noche. Antes de presentar, queda sitio para una cosa que nadie te pidió.

### Tareas en el HUD

- Liberar el bastidor de traslado
- Cotejar la habilitación de los cuidadores
- Recorrer el pasillo de contención

### Qué puede hacer el jugador

Cada entrada es un objeto o una persona de la sala. Las entradas *confirmar* gastan una acción y hacen avanzar el reloj del turno; las de *leer* son gratis. Las condiciones dicen qué debe haber ocurrido antes.

#### row_board (objeto, gratis)

Pregunta: "Leer el panel sobre la esclusa"

> BLOQUE G — PASILLO DE CONTENCIÓN — EN TOLERANCIA. Dice eso desde antes de que empezara tu turno, y el bloque ha estado retenido todo el tiempo. Debajo, el registro de la cámara del pasillo: noventa segundos perdidos a las 02:41, archivados como fallo de soporte.

#### locker_row (objeto, gratis)

Pregunta: "Leer los números de las taquillas"

> Ocho taquillas de EPI, una por cuidador de la serie MV: seis con placa del 01 al 06, dos placas en blanco. La numeración no vuelve a empezar al otro lado del tabique, en el de los corrales. La primera placa de celda dice 07.

#### ration_notice (objeto, gratis)

Pregunta: "Leer el aviso de la cocina"

> LÍNEA DE RACIÓN 9 — SUPLEMENTADA CON CISTEÍNA — CONTINUA — RETIRADA NO AUTORIZADA. Debajo, con la misma impresión, el horario de alimentación del pasillo. El aviso está clavado en la cocina de la tripulación.

#### crew_listing (objeto, gratis)

Pregunta: "Leer la lista de tripulación"

> OH-0031 / r3 — MV-04 — MODIFICADO, SB-17 — R-4. Mara Vale es ahora un sello de revisión, y la clase de retención dice qué pasa con el expediente cuando ella se detenga.

#### transfer_terminal (objeto, confirmar - el tiempo avanza)

*se cierra al tener: rack_logged, report_only*

Pregunta: "¿Registrar las tiras del bastidor y liberar 6-E a la línea fría?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Bastidor BIO-6, sublote 6-E, liberado a la línea fría con clase de admisión K-BLACK, clave C0-ASH. El retorno de SG-2 de HC-9 viaja con él. El pie ORIG-ACC de cada tira indica el número de entrada con que se archivó por primera vez, con un prefijo que esta serie dejó de usar hace años. Su clase de retención dice cuánto tiempo se guarda el expediente y cómo se cierra.

*Prueba archivada:* **ORIG-ACC en la tira del bastidor** (de Terminal de traslado)

> Bastidor BIO-6, sublote 6-E, viaja con el retorno de SG-2 bajo HC-9. Cada tira imprime los mismos tres campos: MARCADOR DE LINAJE EV-0143, RETENCIÓN R-1, ORIG-ACC VG-0031. Texto estándar al pie, en seis puntos: el número de entrada con que este expediente se archivó por primera vez. Los números de entrada no se reasignan.

#### clearance_console (terminal, confirmar - el tiempo avanza)

*requiere: rack_logged; se cierra al tener: clearance_logged, report_only*

Pregunta: "¿Marcar el cotejo de habilitaciones de los cuidadores de esta noche?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Ocho credenciales, ocho coincidencias. MV-06: Clase 3, cuarenta horas, norma rectora OH-0092. El cotejo pasa: dos sujetos, dos normas, ningún conflicto. Tu propia tarjeta llega hasta cuatro décimas de parte por millón. El medidor de la galería, a tu espalda, marca dos décimas.

*Prueba archivada:* **La norma que rige a MV-06** (de Consola de habilitaciones)

> CUIDADOR MV-06. Norma rectora OH-0092 (ORIG-ACC VG-0009 según el índice). Marcador de elegibilidad OH-0044, solo identificación, ORIG-ACC VG-0031. Habilitado Clase 3, cuarenta horas por ciclo, eliminación según la norma. Retención R-4. La cepa de la misma hoja se rige por EV-0114 con retención R-1, y OH-0092 no se puede abrir desde la lista de tripulación.

#### cell_seven (objeto, confirmar - el tiempo avanza)

*requiere: clearance_logged; se cierra al tener: row_logged, report_only*

Pregunta: "¿Confirmar las lecturas del pasillo con el panel?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Diez celdas coinciden con el panel. La celda 14 es una silueta tras un cristal esmerilado y la celda 11 es una cifra de masa y un sonido. La celda 7 está en su ciclo de servicio con la ventana despejada, y el animal de dentro se acicala un antebrazo, sin prisa, como hace algo cuando nada va mal. La persiana baja mientras todavía escribes.

*Prueba archivada:* **Celda 7, cláusula 4** (de Placa de la celda 7)

> Atornillada a la altura del pecho junto a la ventana: NORMA EV-0114, ATMÓSFERA CLASE 3, CLÁUSULA 4 — EXPOSICIÓN CONTINUA NO SUPERIOR A 40 h POR CICLO. Pie: ORIG-ACC VG-0009. El sello de revisión dice r1. Nunca se ha modificado. Un espécimen no trabaja por turnos.

#### cell_seven (objeto, confirmar - el tiempo avanza)

*requiere: holm_questioned; se cierra al tener: side_channel_spent, names_read, report_only*

Pregunta: "¿Leer lo que hay rayado dentro del marco de la celda 7?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Abajo en el marco, donde no llega la fregona: nombres. No números de entrada: nombres, de tres manos distintas, los más antiguos tachados y rehechos con la letra más nueva que usa la tripulación. Tras la persiana bajada, algo en la celda 7 cambia el peso de lado mientras los lees. No hace ningún ruido.

*Prueba archivada:* **Nombres, no números** (de Celda 7)

> Dentro del marco de la celda 7, rayados abajo y alisados por el roce: nombres de varias manos, los más antiguos tachados y reescritos con la letra más nueva de la tripulación. Alguien que trabaja en este pasillo ha estado poniendo nombre a la cepa, y alguien más ha estado manteniendo los nombres al día.

#### archive_index (terminal, confirmar - el tiempo avanza)

*requiere: row_logged; se cierra al tener: index_resolved, report_only*

Pregunta: "¿Resolver el prefijo VG extinto con la serie actual?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> El índice está catalogado como equipo y no como registros, así que responde a lo que se le pregunte. El VG-0009 de la placa devuelve dos sucesores vivos: EV-0114 y OH-0092. Debajo está el certificado que cerró la serie VG en EV y OH, y dice RESIDUO 0: ningún número de entrada, según él, pasó a ambas.

*Prueba archivada:* **Migración M-3, residuo cero** (de Índice del archivo frío)

> CERTIFICADO DE CIERRE M-3. Serie VG cerrada, redistribuidos 331 de 331, EV 214, OH 117, RESIDUO 0; residuo es cualquier número de entrada que pasó a ambas series. Consulta VG-0009: dos sucesores vivos, EV-0114 y OH-0092, ambos ORIG-ACC VG-0009, ambos remiten a una sola caja del estante C-Cold 4.

#### holm (persona, confirmar - el tiempo avanza)

*requiere: index_resolved; se cierra al tener: holm_questioned, report_only*

Pregunta: "¿Preguntar a Holm qué clase de ausencia es la de OH-0092?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> No toca la terminal. Un fallo recibe una orden de trabajo, dice. Una purga recibe una lápida con el número todavía en ella. Esta recibió un recuento. Ella misma cortó los noventa segundos de la cámara del pasillo a las 02:41 y los archivó como fallo, porque un fallo es la clase de ausencia por la que nadie convoca a nadie.

*Prueba archivada:* **Un recuento que no cuadra** (de Ester Holm)

> Holm clasifica ausencias para ganarse la vida. Un fallo de soporte deja la fila presente y marcada como ilegible. Una purga por retención deja una lápida: el número se conserva, el título se sustituye. Una capa de autorización no deja ninguna fila y sí un recuento de cabecera que no cuadra. La cabecera de la serie OH dice 117. El listado muestra 116, y no hay ninguna lápida en él.

#### holm (diálogo, confirmar - el tiempo avanza)

*requiere: holm_questioned; se cierra al tener: side_channel_spent, holm_pressed, report_only*

Pregunta: "¿Preguntar a Holm adónde van los registros que no se pueden modificar?"

Confirmación: "CONFIRMAR — EL TIEMPO AVANZA"

> Da dos golpecitos en el armario del archivo. Cada registro de esta cubierta se replica en un depósito al que la cadena del Mando no llega; lo construyeron quienes la precedieron, y la habilitación para borrarlo nunca se creó. Lo dice como quien enuncia una norma contra incendios. Luego vuelve a archivar.

*Prueba archivada:* **El depósito que nadie puede modificar** (de Ester Holm)

> El archivo del pasillo replica cada registro en un depósito sellado fuera del alcance de la cadena del Mando. Nada de lo archivado allí se puede editar, reclasificar ni tachar; la habilitación para hacerlo no existe en esta nave. Holm lo mantiene como lo hicieron quienes la precedieron: en silencio, y como condición para que la cubierta funcione.

#### report_panel (informe, confirmar - el tiempo avanza)

*requiere: holm_questioned; se cierra al tener: report_submitted*

Pregunta: "¿Cerrar este informe y terminar el turno?"

Confirmación: "PRESENTAR — EL TIEMPO AVANZA — NO SE PUEDE CORREGIR"

> Se cierra el expediente del turno. El Bloque G sigue abierto bajo el incidente GC-6.

### Alarmas durante el turno

**Tras la acción 1 - ACCIÓN 1 — Bloque G retenido, Clase 3**

*Subtítulo:* [Tono ámbar continuo: el Bloque G sigue en retención de Clase 3]

HOLM:
> Eres la cuarta persona esta noche que lee ese bastidor en voz alta. Las otras tres tenían llaves.

**Tras la acción 6 - ACCIÓN 6 — Acceso al archivo marcado; bloque cerrado**

*Subtítulo:* [Cierre de mamparo: Bloque G cerrado para auditoría]

HOLM:
> Reemitirán el certificado por la mañana. Los certificados son fáciles. Pregúntame dentro de una semana qué dice la etiqueta del estante.

### El tablero del caso

Casillas que el jugador llena antes de presentar:

- **¿Dónde se archivó esto por primera vez?** - admite Evidence, Time
- **¿Quién se rige por qué norma?** - admite Evidence
- **¿Qué mantiene en pie la división?** - admite Evidence, Time
- **¿Qué se decidió antes de que nadie estuviera aquí?** - admite Evidence

### Conclusiones del informe (el jugador presenta una)

1. Dos programas, uno que toma prestado del otro: el límite de exposición de la cepa se escribió después de dividirse la serie y se copió a la tripulación, así que un cuidador está habilitado a un límite escrito para un animal.
2. La norma de la tripulación fue purgada: OH-0092 cayó bajo su clase de retención al dividirse la serie, y por eso la habilitación de MV-06 cita una norma que no se abre.
3. La tripulación y la cepa son dos ramas de un mismo programa: la norma que fija las horas de un cuidador y la atornillada a la celda 7 comparten un número de entrada más antiguo que ambas series.

### Tras presentar - INFORME PRESENTADO — TURNO TRES

> Tu informe entra en el expediente de Genética. La celda 7 sigue con la persiana bajada. El bastidor que liberaste llega a la línea fría a las 05:12 y lo firma MV-06, cuya habilitación se renueva en el ciclo de despertar bajo OH-0092.

MANDO:
> MANDO: La estructura de las series es un asunto administrativo y no constituye prueba de la estructura del programa. Tus informes de la Bahía C y del Anillo B se han consolidado con este bajo el incidente GC-6.

> HOLM: No pongas mi nombre en el informe. Pon el número.

### Tarjeta de cierre - FIN DEL TURNO TRES

> El pasillo de contención queda registrado y cerrado. El panel de la esclusa dijo lo mismo todo el turno: BLOQUE G — PASILLO DE CONTENCIÓN — EN TOLERANCIA.


---

## La pregunta final - CICLO DE DESPERTAR EN CUARENTA MINUTOS

> Hay tres turnos redactados a tu nombre y ninguno ha recibido respuesta. En el ciclo de despertar la bitácora sale de tus manos. Lo que le pase antes de eso es lo último que decides en esta nave.

- **Entregar la bitácora tal como está** - Sube por la cadena.
  Súbela por la cadena, como toda bitácora de turno. Está completa, está firmada, y le corresponde al Mando leerla.
- **Contrafirmar los informes de incidente** - Un segundo nombre: el tuyo.
  SB-17 contra MV-04, y los dos que vienen detrás. El papeleo ya está redactado; solo necesita un segundo nombre bajo el primero.
- **Acabar con el Anillo de cultivo B esta noche** - Nada vive ahí dentro.
  Corta el circuito de dosificación y abre el anillo al vacío. Lo que esté creciendo ahí deja de crecer. Igual que todo lo demás que haya dentro.
- **Ponerla donde no se pueda borrar** *(solo abierta si las tres conclusiones presentadas eran verdaderas)* - Fuera del alcance del Mando.
  El archivo de Ester Holm copia cada registro en un depósito al que el Mando no llega. Todo lo que tienes lleva marca de tiempo. Copiado allí, deja de ser tu palabra.

### FINAL — OBEDIENCIA

> Tu bitácora sube a las 05:12 y se acusa recibo a las 05:19. Nada en el acuse contradice nada de lo que escribiste. Esa es la parte en la que pensarás después: no le hacía falta.

> La Bahía C reabre. El Anillo de cultivo B informa de un rendimiento dentro de la tolerancia del programa. El Bloque G pasa su ciclo de despertar según lo previsto y la serie MV ficha con todos los demás.

> MANDO: Tu expediente está completo y tus conclusiones constan. La supervivencia exige que cierta información viaje en una sola dirección. Lo entenderás mejor desde el otro extremo.

### FINAL — CHIVO EXPIATORIO

> Pones tu nombre bajo los informes de incidente. Te lleva cuatro minutos. Tres nombres salen de la lista de tripulación antes del ciclo de despertar y no se sustituyen, porque la lista ya se había modificado para preverlo.

> MARA: Creía que estabas leyendo la cubierta. Estuvo en la cubierta todo el tiempo y tú firmaste el papel.

> El programa no pierde nada. Nunca le faltó cepa, y la tripulación siempre fue cepa. Tú liberaste la tira que lo decía.

### FINAL — RUINA

> Cortas el circuito de dosificación a las 04:40 y despresurizas el Anillo B a las 04:44. El segundo crecimiento muere en menos de un minuto. También el Banco A, la estera de raíces bajo él y once mil litros del agua que ambos depuraban.

> Las etiquetas decían para qué era. El retorno de aire sobre las bandejas decía qué más estaba haciendo. El anillo era el arma y los pulmones.

> La nave hace la travesía con aire almacenado y raciones reducidas. El programa se reconstruye a partir de la cepa en contención en menos de un año, porque la cepa en contención nunca estuvo en el Anillo B.

### FINAL — QUE CONSTE (el final bueno)

> Ester Holm no pregunta qué es. Toma la bitácora, compara las marcas de tiempo con las suyas y la archiva por número en el depósito al que el Mando nunca ha podido llegar. Le lleva once minutos.

> Para el ciclo de despertar está en cuatro sitios. Al final de la semana está en una audiencia, y es lo primero en esta nave en seis años a lo que el Mando debe responder en vez de acusar recibo.

> MARA: Una audiencia. Todas las credenciales modificadas en una sala con el Mando, y esta vez es el Mando quien firma la parada.

> Nada se deshace. BIO-6 sigue en la línea fría, el Anillo B sigue cultivando lo que se construyó para cultivar, y la serie MV sigue fichando cada ciclo de despertar bajo un expediente modificado.

> Pero la cadena está escrita ahora, con nombres, y ya no te toca cargarla a solas. Eso no es un rescate. En esta nave, a esta hora, es todo lo que un turno podía hacer.


---

## Solucionario (leer al final)

- Turno 1, conclusión 1: falsa; requiere indicios seal_marks, manifest_override
- Turno 1, conclusión 2: **VERDADERA** (canónica); requiere indicios camera_2314, command_access
- Turno 1, conclusión 3: falsa; requiere indicios manifest_override, command_access
  - el indicio "Precinto C-17, rehecho después" sirve para: moved_accessed, contradicts
  - el indicio "Contrafirma bajo la línea de traslado" sirve para: authorized, supports
  - el indicio "Cuna 2-4, vacía a las 23:14" sirve para: was_at, occurred_before_after, contradicts
  - el indicio "Campo de operador, un nivel arriba" sirve para: authorized, occurred_before_after, supports, contradicts
- Turno 2, conclusión 1: **VERDADERA** (canónica); requiere indicios index_fail, closure_tags
- Turno 2, conclusión 2: falsa; requiere indicios index_fail, growth_front
- Turno 2, conclusión 3: falsa; requiere indicios dosing_bypass, index_fail
  - el indicio "Derivación sin dosificar" sirve para: supports, moved_accessed
  - el indicio "Frente de mortandad en avance" sirve para: moved_accessed, contradicts, was_at
  - el indicio "Una palabra forestal" sirve para: contradicts
  - el indicio "Ensayo SG-2: ENSAYO FALLIDO" sirve para: supports, occurred_before_after, contradicts
  - el indicio "Etiquetas impresas antes de la admisión" sirve para: occurred_before_after, supports
- Turno 3, conclusión 1: falsa; requiere indicios cell_placard, clearance_pair
- Turno 3, conclusión 2: falsa; requiere indicios clearance_pair, holm_taxonomy
- Turno 3, conclusión 3: **VERDADERA** (canónica); requiere indicios custody_strip, concordance_hit
  - el indicio "ORIG-ACC en la tira del bastidor" sirve para: occurred_before_after, supports
  - el indicio "La norma que rige a MV-06" sirve para: authorized, contradicts
  - el indicio "Celda 7, cláusula 4" sirve para: was_at, supports
  - el indicio "Migración M-3, residuo cero" sirve para: occurred_before_after, contradicts
  - el indicio "Un recuento que no cuadra" sirve para: contradicts, supports

Finales por elección: accept_command -> obedience, blame_workers -> scapegoat, destroy_weapon -> ruin, redirect -> redirect
