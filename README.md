# GymReservas | Guía de instalación y demostración

Proyecto de escritorio en C# Windows Forms, .NET Framework 4.8 y SQL Server. Se parte del ZIP enviado por el estudiante: se conservan sus cuatro capas, Login, Registro, panel principal y diseño de Usuarios. Se completan los módulos pendientes, se unifica la paleta negro/verde y se usa **Swis721 Blk BT, Italic** solo para títulos; el resto de controles usa Segoe UI. La fuente no se incluye: si no está instalada, Windows seleccionará una sustituta. Se ajustaron tamaños para evitar espacios innecesarios y controles cortados. Se retiró el formulario temporal Form1 de prueba de conexión. El diseño de formularios nuevos se puede abrir en el diseñador; algunos indicadores y columnas se crean en ejecución.

## 1. Preparación en Windows

1. Conserva tu carpeta anterior como respaldo. Extrae el ZIP final en otra carpeta.
2. Abre SSMS y conéctate a `LEGERB\SQLEXPRESS02` (o a tu propia instancia, si es diferente). Haz respaldo de la base de datos antes de actualizarla si contiene datos importantes.
3. Abre **GymReservas.sql** incluido en esta carpeta y ejecútalo completo con F5. Este script crea la BD si no existe y actualiza los procedimientos que usa el proyecto. Agrega precio y duración pactados a las reservas para conservar el historial. No borra usuarios, servicios ni reservas. Si ya existían reservas, los valores pactados faltantes se inicializan con el precio/duración actual del servicio. Si se modificaron datos de prueba, el script no restablece contraseñas ni estados existentes.
4. Comprueba que `SELECT COUNT(*) FROM dbo.Reservas;` devuelva 0 si aún no realizaste reservas. No ejecutes el script antiguo de la primera versión descargada: sus procedimientos no coinciden con esta solución.
5. Abre `GymReservas.slnx` en tu Visual Studio (también se incluye `GymReservas.sln` para versiones anteriores). Asegúrate de tener el desarrollo de escritorio .NET y el paquete de destino de .NET Framework 4.8.
6. En Solution Explorer, clic derecho en UI > Set as Startup Project. Revisa `UI/App.config`: la cadena de conexión ya contiene tu instancia y autenticación de Windows. En otro equipo, sustituye el nombre del servidor. Build > Rebuild Solution; luego F5.

## 2. Correos de prueba (Papercut SMTP)

Descarga el instalador oficial de escritorio para Windows en https://www.papercut-smtp.com/getting-started/ o desde https://github.com/ChangemakerStudios/Papercut-SMTP/releases. Instala y abre Papercut; confirma en sus logs que escucha en `127.0.0.1:25`. No necesitas instalar un servicio adicional. El App.config ya usa ese host y puerto, sin contraseña ni SSL. Si el puerto está ocupado, cambia el puerto en las opciones de Papercut y en App.config (por ejemplo, 2525), y recompila. Mantén Papercut abierto durante las pruebas. Los mensajes se capturan localmente, no llegan a los buzones reales. Si falla SMTP, la reserva permanece guardada y se muestra un aviso.

## 3. Credenciales iniciales de demostración

| Rol | Correo | Contraseña |
|---|---|---|
| Administrador | admin@gym.local | Admin123! |
| Cliente | cliente@gym.local | Cliente123! |

Solo son cuentas ficticias de prueba. Si las cuentas ya existían con otra contraseña, conservan esa contraseña. No uses contraseñas personales en la aplicación ni en el video.

## 4. Pruebas manuales (pendientes de ejecutar en Windows)

- Login: ambos roles, contraseña incorrecta, campos vacíos y mostrar contraseña. Registro: campos obligatorios, contraseñas diferentes, cuenta nueva y duplicada.
- Administrador: abrir Usuarios; comprobar listado/buscador; registrar un cliente ficticio, editarlo y desactivarlo; verificar que no puede iniciar sesión; reactivarlo. No desactivar las cuentas base.
- Servicios: registrar un servicio ficticio con precio/duración válidos, editar y desactivar; comprobar que no se ofrece al cliente. Los cambios de precio o duración aplican a futuras reservas, no alteran valores pactados.
- Reservas: con Papercut abierto, elegir un servicio activo y hora futura; confirmar; verificar correo. Intenta otra reserva del mismo servicio en horario superpuesto; debe rechazarse. Reserva en una fecha pasada; debe rechazarse. Selecciona la reserva original, modifica fecha/hora y pulsa Reprogramar; verifica correo. Selecciona y cancela; verifica correo. Prueba reservar de nuevo el espacio liberado. Se usa capacidad de una reserva simultánea por servicio. El administrador solo puede marcar Completada cuando haya finalizado el horario.
- Cliente: confirmar que no aparecen Usuarios ni Reportes; que los servicios son de solo lectura y que las reservas mostradas son exclusivamente propias. No hay permiso para completar reservas.
- Reportes: elegir rango de fechas, usuario y estado; comprobar tabla, total, cancelaciones, ingresos estimados (confirmadas y completadas, no canceladas) y gráfico. Los indicadores corresponden al filtro actual.
- Menú: revisar tarjetas, volver de los módulos y cerrar sesión. El indicador de usuarios solo se muestra al administrador.

Antes de grabar, conserva una base de demostración vacía de reservas. Si hiciste pruebas, y **solo si confirmas que todas las reservas de la BD son datos desechables**, puedes limpiar la tabla en SSMS con `DELETE FROM dbo.Reservas;` dentro de `GymReservas`. No se incluye esa instrucción en el script de instalación para evitar pérdidas. Conserva los dos usuarios y los tres servicios iniciales. Los identificadores pueden saltar números y no afecta el funcionamiento. Si tienes datos personales de prueba, utiliza datos ficticios para el video y no compartas capturas con correos personales.

## 5. Guion para video (5 a 8 minutos)

1. Presentación: “GymReservas es un sistema de escritorio que administra usuarios, servicios y reservas de un gimnasio”.
2. Arquitectura: mostrar la solución de cuatro proyectos, Entities, DAL, BL y UI. Mostrar Sesion.cs como Singleton y un procedimiento SQL. Explicar parámetros tipados, hash PBKDF2 y validación de horarios.
3. Iniciar sesión como administrador: mostrar menú, indicadores, usuarios y servicios. Demostrar creación o edición de un registro ficticio, búsqueda y estado activo.
4. Crear una reserva, mostrar el mensaje en Papercut, intentar una reserva que se superpone, reprogramar y cancelar; mostrar la bandeja de Papercut.
5. Abrir reportes y demostrar filtros, totales y gráfico. Cerrar sesión. Ingresar como cliente y demostrar permisos limitados e historial propio.
6. Cierre: explicar que las reservas se cancelan sin eliminarse y que el sistema conserva la información pactada.

## 6. Entrega

Enviar ZIP de código fuente sin bin, obj ni .vs, script GymReservas.sql y video MP4 o enlace de YouTube con permisos habilitados. El ZIP facilitado ya excluye las carpetas de compilación/caché. Si vuelves a comprimir después de compilar, exclúyelas otra vez. No compartas datos o contraseñas personales.

## Estado de verificación

Se revisaron los archivos fuente, referencias de proyectos, eventos de diseñadores, correspondencia DAL/SQL y estructura del código. No se pudo compilar ni ejecutar Windows Forms, SQL Server o SMTP desde el entorno de edición. Las pruebas manuales de arriba son necesarias antes de afirmar que todo funciona. El SQL se reconstruyó a partir del esquema y procedimientos desarrollados en la conversación y de las llamadas DAL del ZIP; no se recibió la última versión local de tu script. No se incluye ningún video grabado ni se modificó tu base de datos local.
