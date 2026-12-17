"""Verifica que los JARs ejecutables construidos incluyen Actuator."""
from pathlib import Path
from zipfile import ZipFile
import re

modules = [
    "eureka-server", "api-gateway", "auth-service", "cliente-service",
    "pedido-service", "conductor-service", "flota-service",
    "programacion-service", "viaje-service", "combustible-service",
    "notification-service",
]

for module in modules:
    jars = list(Path(module, "target").glob(module + "-*.jar"))
    jars = [jar for jar in jars if not jar.name.endswith(("-sources.jar", "-javadoc.jar"))]
    if len(jars) != 1:
        raise SystemExit(f"{module}: se esperaba un unico JAR ejecutable; encontrados {len(jars)}")
    with ZipFile(jars[0]) as archive:
        names = archive.namelist()
        if not any(re.fullmatch(r"BOOT-INF/lib/spring-boot-actuator-[0-9].*\.jar", name) for name in names):
            raise SystemExit(f"{module}: el JAR empaquetado no contiene Spring Boot Actuator")
    print(f"OK: Actuator empaquetado en {module}")
