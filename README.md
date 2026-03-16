# Advanced System Monitor
# Lab 1 Sistemas Operativos
## Samuel Puerta 

Un conjunto de scripts en Bash diseñados para monitorear el rendimiento del sistema, registrar métricas en segundo plano, generar reportes resumidos y emitir alertas cuando los recursos superan umbrales críticos.

## Requisitos Previos

Para ejecutar este proyecto, necesitas un entorno Linux (nativo o a través de WSL en Windows) con las siguientes herramientas básicas instaladas:

- **Bash**: El intérprete de comandos principal (`bash`).
- **Utilidades del Sistema**: Herramientas comunes que suelen venir preinstaladas en la mayoría de las distribuciones (Ubuntu, Debian, CentOS, etc.):
  - `top` y `free` (o `vmstat`) para lectura de CPU y RAM.
  - `awk`, `grep`, `sed`, `cut`, `sort` para procesamiento de texto.
  - `ip` (paquete `iproute2`) para estadísticas de red.
  - `bc` para cálculos matemáticos con decimales.

## Ejecución del Proyecto

El proyecto está diseñado para ser controlado desde un único menú interactivo.

1. **Otorga permisos de ejecución** a todos los scripts (solo la primera vez):
   ```bash
   chmod +x *.sh
   ```

2. **Ejecuta el menú principal**:
   ```bash
   ./main_monitor.sh
   或者
   bash main_monitor.sh
   ```

Desde el menú podrás iniciar el monitoreo, ver métricas en tiempo real, generar reportes diarios o revisar las alertas del sistema. Todos los logs y reportes se guardarán automáticamente en tu directorio personal bajo la carpeta `~/system_monitor_logs/`.

---

## Estructura de Archivos

Una descripción general de lo que hace cada script en el proyecto:

### 1. `main_monitor.sh`
**El Panel de Control Principal**. Es el punto de entrada para interactuar con el sistema. Proporciona un menú de texto interactivo que te permite llamar a las funciones de los demás scripts de forma sencilla (iniciar/detener el demonio, ver estadísticas en vivo, generar reportes, etc.). También acepta argumentos por línea de comandos (ej. `--daemon`, `--report`).

### 2. `advanced_system_monitor.sh`
**El Motor de Recolección de Datos**. Se encarga de extraer la información pesada del sistema (Uso de CPU, RAM, estadísticas de red, procesos que más consumen). Puede ejecutarse en modo "demonio" (`--daemon`) para quedarse corriendo en segundo plano y registrar datos silenciosamente cada 5 minutos en archivos CSV listos para ser analizados. También cuenta con funciones analíticas como detectar posibles fugas de memoria (`--leak-check`).

### 3. `alert_system.sh`
**El Sistema de Alertas**. Evalúa el estado actual del sistema comparándolo contra umbrales predefinidos (por ejemplo, si la RAM supera el 90% o la carga de CPU es muy alta de manera sostenida). Si detecta problemas, lo registra en un archivo de historial de alertas (`alerts.log`) con su respectivo nivel de advertencia.

### 4. `generate_report.sh`
**El Generador de Resúmenes**. Toma todos los datos crudos (archivos CSV) recopilados por el script monitor durante el día y los consolida en reportes fáciles de leer. Genera automáticamente 3 formatos de salida:
- Un reporte rápido en Texto Plano (`.txt`).
- Una sola línea resumida en CSV para históricos (`.csv`).
- Un dashboard visual en HTML con estilos integrados (`.html`).
