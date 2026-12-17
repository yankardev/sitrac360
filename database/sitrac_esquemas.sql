-- Preparacion no destructiva de los esquemas locales de SITRAC360.
-- Ejecutar con un usuario autorizado para crear bases de datos.
-- No importa registros demo, no elimina ni modifica datos existentes.
CREATE DATABASE IF NOT EXISTS sitrac_auth CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_clientes CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_pedidos CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_conductores CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_flota CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_programaciones CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_viajes CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_combustible CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
CREATE DATABASE IF NOT EXISTS sitrac_notificaciones CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
