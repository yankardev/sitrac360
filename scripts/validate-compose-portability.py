"""Validaciones de configuracion efectiva sin mostrar claves de Compose."""
import json
import subprocess

def require(condition, message):
    if not condition:
        raise SystemExit(message)

result = subprocess.run(
    ["docker", "compose", "config", "--format", "json"],
    check=True, capture_output=True, text=True,
)
services = json.loads(result.stdout)["services"]
# Los nombres son generados por Compose a partir del proyecto y el servicio.
# Evita conflictos con contenedores de una instalacion anterior.
for service, config in services.items():
    require(not config.get("container_name"), f"Nombre global fijo no permitido: {service}")

ports = {
    "eureka-server": 8761, "api-gateway": 8080, "auth-service": 8081,
    "cliente-service": 8082, "pedido-service": 8083, "conductor-service": 8084,
    "flota-service": 8085, "programacion-service": 8086, "viaje-service": 8087,
    "combustible-service": 8090, "notification-service": 8091,
}
gateway_ports = services["api-gateway"].get("ports", [])
require(any(str(port.get("target")) == "8080" and str(port.get("published")) == "8088"
            for port in gateway_ports),
        "Gateway debe publicar 8088 en el host y conservar 8080 dentro de Docker.")
db_urls = {
    "auth-service": "MYSQL_URL", "cliente-service": "MYSQL_CLIENTE_URL",
    "pedido-service": "MYSQL_PEDIDO_URL", "conductor-service": "MYSQL_CONDUCTOR_URL",
    "flota-service": "MYSQL_FLOTA_URL", "programacion-service": "MYSQL_PROGRAMACION_URL",
    "viaje-service": "MYSQL_VIAJE_URL", "combustible-service": "MYSQL_COMBUSTIBLE_URL",
    "notification-service": "MYSQL_NOTIFICATION_URL",
}
mysql_password = services["mysql"]["environment"].get("MYSQL_ROOT_PASSWORD")
rabbit = services["rabbitmq"]["environment"]
require(bool(mysql_password), "MySQL necesita una clave para la demo integrada.")
require(bool(rabbit.get("RABBITMQ_DEFAULT_PASS")), "RabbitMQ necesita una clave.")
for name, port in ports.items():
    env = services[name]["environment"]
    require(str(env.get("SERVER_PORT")) == str(port), f"Puerto HTTP incorrecto: {name}")
    require(bool(services[name].get("healthcheck", {}).get("test")), f"Falta healthcheck: {name}")
    health_command = " ".join(services[name]["healthcheck"]["test"])
    require("$SERVER_PORT/actuator/health" in health_command,
            f"Healthcheck debe expandir SERVER_PORT dentro del contenedor: {name}")
    if name in db_urls:
        require(env.get(db_urls[name], "").startswith("jdbc:mysql://mysql:3306/"), f"URL MySQL incorrecta: {name}")
        require(env.get("MYSQL_PASSWORD") == mysql_password, f"Clave MySQL inconsistente: {name}")
        require(env.get("MYSQL_USER") == "root", f"Usuario MySQL inconsistente: {name}")
for name in ["programacion-service", "viaje-service", "combustible-service", "notification-service"]:
    environment = services[name]["environment"]
    prefix = "RABBITMQ_" if name == "notification-service" else "SPRING_RABBITMQ_"
    user = prefix + ("USER" if name == "notification-service" else "USERNAME")
    require(environment.get(prefix + "HOST") == "rabbitmq", f"Host RabbitMQ incorrecto: {name}")
    require(environment.get(prefix + "PASSWORD") == rabbit["RABBITMQ_DEFAULT_PASS"], f"Clave RabbitMQ inconsistente: {name}")
    require(environment.get(user) == rabbit["RABBITMQ_DEFAULT_USER"], f"Usuario RabbitMQ inconsistente: {name}")
for name, values in {
    "pedido-service": {"CLIENTE_SERVICE_URL": "http://cliente-service:8082"},
    "programacion-service": {
        "PEDIDO_SERVICE_URL": "http://pedido-service:8083",
        "CONDUCTOR_SERVICE_URL": "http://conductor-service:8084",
        "FLOTA_SERVICE_URL": "http://flota-service:8085",
    },
    "viaje-service": {"PROGRAMACION_SERVICE_URL": "http://programacion-service:8086"},
    "combustible-service": {"PROGRAMACION_SERVICE_URL": "http://programacion-service:8086"},
}.items():
    for key, value in values.items():
        require(services[name]["environment"].get(key) == value, f"URL interna incorrecta: {name}/{key}")
for name in ("mysql", "rabbitmq", "frontend"):
    require(bool(services[name].get("healthcheck", {}).get("test")), f"Falta healthcheck: {name}")
mysql_health = " ".join(services["mysql"]["healthcheck"]["test"])
require("$MYSQL_ROOT_PASSWORD" in mysql_health,
        "Healthcheck MySQL debe expandir MYSQL_ROOT_PASSWORD dentro del contenedor.")
print("OK: 11 servicios Spring, infraestructura, frontend, credenciales, healthchecks y URLs internas coherentes.")
