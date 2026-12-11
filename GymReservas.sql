-- GymReservas | Instalación y actualización no destructiva.
-- Ejecutar completo en SSMS, conectado a la instancia del proyecto.
-- Conserva los usuarios, servicios y reservas existentes. No restaura contraseñas.
IF DB_ID(N'GymReservas') IS NULL CREATE DATABASE GymReservas;
GO
USE GymReservas;
GO
IF OBJECT_ID(N'dbo.Usuarios', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Usuarios (
        IdUsuario INT IDENTITY(1,1) PRIMARY KEY,
        Nombre NVARCHAR(100) NOT NULL,
        Correo NVARCHAR(120) NOT NULL UNIQUE,
        [Contraseña] NVARCHAR(256) NOT NULL,
        Rol NVARCHAR(20) NOT NULL CHECK (Rol IN ('Administrador','Cliente')),
        Estado BIT NOT NULL DEFAULT 1
    );
END;
IF OBJECT_ID(N'dbo.Servicios', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Servicios (
        IdServicio INT IDENTITY(1,1) PRIMARY KEY,
        Nombre NVARCHAR(100) NOT NULL,
        [Descripción] NVARCHAR(250) NULL,
        Precio DECIMAL(10,2) NOT NULL CHECK (Precio >= 0),
        [Duración] INT NOT NULL CHECK ([Duración] > 0),
        Estado BIT NOT NULL DEFAULT 1
    );
END;
IF OBJECT_ID(N'dbo.Reservas', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Reservas (
        IdReserva INT IDENTITY(1,1) PRIMARY KEY,
        IdUsuario INT NOT NULL REFERENCES dbo.Usuarios(IdUsuario),
        IdServicio INT NOT NULL REFERENCES dbo.Servicios(IdServicio),
        FechaHora DATETIME NOT NULL,
        Estado NVARCHAR(20) NOT NULL DEFAULT 'Confirmada' CHECK (Estado IN ('Confirmada','Cancelada','Completada')),
        DuracionPactada INT NOT NULL,
        PrecioPactado DECIMAL(10,2) NOT NULL
    );
END;
GO
-- Adaptar las tablas creadas en las clases anteriores, sin borrar registros.
IF COL_LENGTH('dbo.Reservas','DuracionPactada') IS NULL
    ALTER TABLE dbo.Reservas ADD DuracionPactada INT NULL;
IF COL_LENGTH('dbo.Reservas','PrecioPactado') IS NULL
    ALTER TABLE dbo.Reservas ADD PrecioPactado DECIMAL(10,2) NULL;
GO
-- Solo si ya había reservas, sus valores iniciales se recuperan del servicio actual.
UPDATE R SET DuracionPactada=COALESCE(R.DuracionPactada,S.[Duración]),
             PrecioPactado=COALESCE(R.PrecioPactado,S.Precio)
FROM dbo.Reservas R JOIN dbo.Servicios S ON R.IdServicio=S.IdServicio
WHERE R.DuracionPactada IS NULL OR R.PrecioPactado IS NULL;
IF EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID('dbo.Reservas') AND name='DuracionPactada' AND is_nullable=1)
    ALTER TABLE dbo.Reservas ALTER COLUMN DuracionPactada INT NOT NULL;
IF EXISTS(SELECT 1 FROM sys.columns WHERE object_id=OBJECT_ID('dbo.Reservas') AND name='PrecioPactado' AND is_nullable=1)
    ALTER TABLE dbo.Reservas ALTER COLUMN PrecioPactado DECIMAL(10,2) NOT NULL;
IF OBJECT_ID('dbo.CK_Reservas_DuracionPactada','C') IS NULL
    ALTER TABLE dbo.Reservas ADD CONSTRAINT CK_Reservas_DuracionPactada CHECK(DuracionPactada>0);
IF OBJECT_ID('dbo.CK_Reservas_PrecioPactado','C') IS NULL
    ALTER TABLE dbo.Reservas ADD CONSTRAINT CK_Reservas_PrecioPactado CHECK(PrecioPactado>=0);
IF NOT EXISTS(SELECT 1 FROM sys.indexes WHERE object_id=OBJECT_ID('dbo.Reservas') AND name='IX_Reservas_Disponibilidad')
    CREATE INDEX IX_Reservas_Disponibilidad ON dbo.Reservas(IdServicio, Estado, FechaHora) INCLUDE(DuracionPactada);
GO
CREATE OR ALTER PROCEDURE dbo.sp_Login @Correo NVARCHAR(120)
AS
BEGIN
    SET NOCOUNT ON;
    SELECT IdUsuario, Nombre, Correo, [Contraseña], Rol, Estado
    FROM dbo.Usuarios WHERE Correo=@Correo AND Estado=1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ListarUsuarios
AS
BEGIN
    SET NOCOUNT ON;
    SELECT IdUsuario, Nombre, Correo, Rol, Estado FROM dbo.Usuarios ORDER BY Nombre;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_RegistrarUsuario
    @Nombre NVARCHAR(100), @Correo NVARCHAR(120), @Contrasena NVARCHAR(256), @Rol NVARCHAR(20)='Cliente'
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS(SELECT 1 FROM dbo.Usuarios WHERE Correo=@Correo)
        THROW 50012, N'El correo ya está registrado.', 1;
    INSERT dbo.Usuarios(Nombre,Correo,[Contraseña],Rol,Estado) VALUES(@Nombre,@Correo,@Contrasena,@Rol,1);
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ActualizarUsuario
    @IdUsuario INT, @Nombre NVARCHAR(100), @Correo NVARCHAR(120), @Rol NVARCHAR(20), @Estado BIT, @Contrasena NVARCHAR(256)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS(SELECT 1 FROM dbo.Usuarios WHERE Correo=@Correo AND IdUsuario<>@IdUsuario)
        THROW 50014, N'El correo ya está registrado.', 1;
    UPDATE dbo.Usuarios SET Nombre=@Nombre, Correo=@Correo, Rol=@Rol, Estado=@Estado,
        [Contraseña]=COALESCE(@Contrasena,[Contraseña]) WHERE IdUsuario=@IdUsuario;
    IF @@ROWCOUNT=0 THROW 50013, N'El usuario no existe.', 1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ListarServicios @SoloActivos BIT=0
AS
BEGIN
    SET NOCOUNT ON;
    SELECT IdServicio,Nombre,[Descripción] AS Descripcion,Precio,[Duración] AS Duracion,Estado
    FROM dbo.Servicios WHERE @SoloActivos=0 OR Estado=1 ORDER BY Nombre;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_RegistrarServicio
    @Nombre NVARCHAR(100), @Descripcion NVARCHAR(250), @Precio DECIMAL(10,2), @Duracion INT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Precio<0 OR @Duracion<=0 THROW 50015, N'Precio o duración no válida.', 1;
    INSERT dbo.Servicios(Nombre,[Descripción],Precio,[Duración],Estado) VALUES(@Nombre,@Descripcion,@Precio,@Duracion,1);
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ActualizarServicio
    @IdServicio INT, @Nombre NVARCHAR(100), @Descripcion NVARCHAR(250), @Precio DECIMAL(10,2), @Duracion INT, @Estado BIT
AS
BEGIN
    SET NOCOUNT ON;
    IF @Precio<0 OR @Duracion<=0 THROW 50017, N'Precio o duración no válida.', 1;
    -- Las reservas conservan duración y precio pactados; los cambios solo afectan nuevas reservas.
    UPDATE dbo.Servicios SET Nombre=@Nombre,[Descripción]=@Descripcion,Precio=@Precio,[Duración]=@Duracion,Estado=@Estado
    WHERE IdServicio=@IdServicio;
    IF @@ROWCOUNT=0 THROW 50016, N'El servicio no existe.', 1;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_RegistrarReserva @IdUsuario INT, @IdServicio INT, @FechaHora DATETIME
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @Duracion INT, @Precio DECIMAL(10,2), @FechaFin DATETIME, @IdReservaGenerado INT;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @FechaHora IS NULL OR @FechaHora<=GETDATE()
            THROW 50001, N'La fecha debe ser futura.', 1;
        -- Bloqueo por servicio: serializa confirmaciones y reprogramaciones simultáneas.
        SELECT @Duracion=[Duración], @Precio=Precio FROM dbo.Servicios WITH(UPDLOCK,HOLDLOCK)
            WHERE IdServicio=@IdServicio AND Estado=1;
        IF @Duracion IS NULL THROW 50003, N'El servicio no está disponible.', 1;
        IF NOT EXISTS(SELECT 1 FROM dbo.Usuarios WITH(UPDLOCK,HOLDLOCK) WHERE IdUsuario=@IdUsuario AND Estado=1)
            THROW 50002, N'El usuario no existe o está inactivo.', 1;
        SET @FechaFin=DATEADD(MINUTE,@Duracion,@FechaHora);
        IF EXISTS(SELECT 1 FROM dbo.Reservas WHERE IdServicio=@IdServicio AND Estado='Confirmada'
            AND FechaHora<@FechaFin AND DATEADD(MINUTE,DuracionPactada,FechaHora)>@FechaHora)
            THROW 50004, N'El horario seleccionado está ocupado.', 1;
        INSERT dbo.Reservas(IdUsuario,IdServicio,FechaHora,Estado,DuracionPactada,PrecioPactado)
            VALUES(@IdUsuario,@IdServicio,@FechaHora,'Confirmada',@Duracion,@Precio);
        SET @IdReservaGenerado=CONVERT(INT,SCOPE_IDENTITY());
        COMMIT TRANSACTION;
        SELECT @IdReservaGenerado AS IdReserva;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT>0 BEGIN ROLLBACK TRANSACTION; END;
        THROW;
    END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ModificarReserva
    @IdReserva INT, @NuevaFechaHora DATETIME=NULL, @NuevoEstado NVARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @IdServicio INT, @Duracion INT, @ServicioActivo BIT, @EstadoActual NVARCHAR(20), @FechaFin DATETIME, @FechaActual DATETIME;
    BEGIN TRY
        BEGIN TRANSACTION;
        IF @NuevoEstado IS NULL OR @NuevoEstado NOT IN ('Confirmada','Cancelada','Completada')
            THROW 50005, N'Estado no válido.', 1;
        SELECT @IdServicio=IdServicio FROM dbo.Reservas WHERE IdReserva=@IdReserva;
        IF @IdServicio IS NULL THROW 50006, N'La reserva no existe.', 1;
        SELECT @ServicioActivo=Estado FROM dbo.Servicios WITH(UPDLOCK,HOLDLOCK) WHERE IdServicio=@IdServicio;
        SELECT @EstadoActual=Estado, @Duracion=DuracionPactada, @FechaActual=FechaHora
            FROM dbo.Reservas WITH(UPDLOCK,HOLDLOCK) WHERE IdReserva=@IdReserva;
        IF @EstadoActual<>'Confirmada' THROW 50007, N'La reserva ya no está activa.', 1;
        IF @NuevoEstado='Confirmada'
        BEGIN
            IF @ServicioActivo=0 THROW 50008, N'El servicio está inactivo.', 1;
            IF @NuevaFechaHora IS NULL OR @NuevaFechaHora<=GETDATE() THROW 50009, N'La fecha debe ser futura.', 1;
            SET @FechaFin=DATEADD(MINUTE,@Duracion,@NuevaFechaHora);
            IF EXISTS(SELECT 1 FROM dbo.Reservas WHERE IdServicio=@IdServicio AND IdReserva<>@IdReserva
                AND Estado='Confirmada' AND FechaHora<@FechaFin AND DATEADD(MINUTE,DuracionPactada,FechaHora)>@NuevaFechaHora)
                THROW 50010, N'El horario está ocupado.', 1;
            SET @FechaActual=@NuevaFechaHora;
        END;
        IF @NuevoEstado='Completada' AND DATEADD(MINUTE,@Duracion,@FechaActual)>GETDATE()
            THROW 50019, N'La reserva todavía no ha terminado.', 1;
        UPDATE dbo.Reservas SET FechaHora=@FechaActual,Estado=@NuevoEstado WHERE IdReserva=@IdReserva;
        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT>0 BEGIN ROLLBACK TRANSACTION; END;
        THROW;
    END CATCH
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ReporteReservas
    @IdUsuario INT=NULL, @FechaInicio DATE, @FechaFin DATE, @Estado NVARCHAR(20)=NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF @FechaInicio IS NULL OR @FechaFin IS NULL OR @FechaInicio>@FechaFin
        THROW 50011, N'El rango de fechas no es válido.', 1;
    SELECT R.IdReserva,R.IdUsuario,U.Nombre AS NombreUsuario,U.Correo,R.IdServicio,S.Nombre AS NombreServicio,
        R.PrecioPactado AS Precio,R.DuracionPactada AS Duracion,R.FechaHora,
        DATEADD(MINUTE,R.DuracionPactada,R.FechaHora) AS FechaFin,R.Estado
    FROM dbo.Reservas R JOIN dbo.Usuarios U ON U.IdUsuario=R.IdUsuario JOIN dbo.Servicios S ON S.IdServicio=R.IdServicio
    WHERE (@IdUsuario IS NULL OR R.IdUsuario=@IdUsuario) AND R.FechaHora>=@FechaInicio
        AND CONVERT(DATE,R.FechaHora)<=@FechaFin AND (@Estado IS NULL OR R.Estado=@Estado)
    ORDER BY R.FechaHora DESC;
END;
GO
CREATE OR ALTER PROCEDURE dbo.sp_ObtenerReserva @IdReserva INT
AS
BEGIN
    SET NOCOUNT ON;
    SELECT R.IdReserva,R.IdUsuario,R.IdServicio,U.Nombre AS NombreUsuario,U.Correo,S.Nombre AS NombreServicio,
        R.PrecioPactado AS Precio,R.DuracionPactada AS Duracion,R.FechaHora,R.Estado
    FROM dbo.Reservas R JOIN dbo.Usuarios U ON U.IdUsuario=R.IdUsuario JOIN dbo.Servicios S ON S.IdServicio=R.IdServicio
    WHERE R.IdReserva=@IdReserva;
END;
GO
-- Datos iniciales de prueba: se insertan solo si faltan. No se modifica ninguna cuenta existente.
IF NOT EXISTS(SELECT 1 FROM dbo.Usuarios WHERE Correo=N'admin@gym.local')
    INSERT dbo.Usuarios(Nombre,Correo,[Contraseña],Rol,Estado) VALUES(N'Administrador General',N'admin@gym.local',N'600000:Cc9S1Mu0zILzSqJYOPLS7Q==:ZN1NJ8fIbej6FYSShEMDneHugJ8WwmVz8njyBfLCBRA=',N'Administrador',1);
IF NOT EXISTS(SELECT 1 FROM dbo.Usuarios WHERE Correo=N'cliente@gym.local')
    INSERT dbo.Usuarios(Nombre,Correo,[Contraseña],Rol,Estado) VALUES(N'Cliente de Prueba',N'cliente@gym.local',N'600000:kqTwUfDkSt/qg0PtG0Vl3w==:gwLAW/gEHwznYJF7N/6jbawywR3VvGrWK5EjbxFFOf8=',N'Cliente',1);
IF NOT EXISTS(SELECT 1 FROM dbo.Servicios WHERE Nombre=N'Spinning')
    INSERT dbo.Servicios(Nombre,[Descripción],Precio,[Duración],Estado) VALUES(N'Spinning',N'Entrenamiento cardiovascular',500.00,60,1);
IF NOT EXISTS(SELECT 1 FROM dbo.Servicios WHERE Nombre=N'Entrenamiento Funcional')
    INSERT dbo.Servicios(Nombre,[Descripción],Precio,[Duración],Estado) VALUES(N'Entrenamiento Funcional',N'Ejercicios de fuerza y resistencia',750.00,45,1);
IF NOT EXISTS(SELECT 1 FROM dbo.Servicios WHERE Nombre=N'Entrenamiento Personalizado')
    INSERT dbo.Servicios(Nombre,[Descripción],Precio,[Duración],Estado) VALUES(N'Entrenamiento Personalizado',N'Entrenamiento con instructor personal',1500.00,90,1);
GO
-- Verificar sin insertar reservas.
EXEC dbo.sp_ListarUsuarios;
EXEC dbo.sp_ListarServicios @SoloActivos=0;
SELECT COUNT(*) AS TotalReservas FROM dbo.Reservas;
GO
