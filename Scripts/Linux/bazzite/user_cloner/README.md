# User Cloner

`user_cloner.sh`: asistente interactivo en Bash para **clonar un perfil de usuario** en Bazzite Linux (Fedora Atomic), copiando sus directorios de datos seleccionados a un usuario nuevo.

## Uso

```bash
chmod +x user_cloner.sh
./user_cloner.sh        # o: bash user_cloner.sh
```

El script guía mediante un asistente de 7 pasos:

1. Selección del usuario origen.
2. Creación del usuario destino.
3. Configuración de la contraseña.
4. Selección de los directorios a copiar.
5. Opciones avanzadas de copia (p. ej. ajustar contextos SELinux).
6. Resumen de la operación y confirmación.
7. Ejecución: crear usuario, copiar datos, ajustar SELinux y verificar el resultado.

## Detalles

- Requiere permisos de administrador: valida con `verificar_root` y usa un fichero de bloqueo (`/var/lock/user_cloner.lock`) para evitar ejecuciones simultáneas.
- Detecta y categoriza los directorios candidatos del usuario de origen; muestra tamaños antes de copiar.
- Registra las acciones y muestra el progreso en la terminal.
- Documentación de desarrollo (convenciones de estilo, ShellCheck, shfmt y estructura interna): ver [`AGENTS.md`](AGENTS.md).

## Advertencias

- La copia de directorios puede ser grande y lenta; revisa el espacio libre.
- Se crea un usuario nuevo y se le asigna contraseña: revisa los nombres antes de confirmar.
