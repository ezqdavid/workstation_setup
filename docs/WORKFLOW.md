# Flujo de trabajo: Dell y lab1

Usa la **Dell como terminal liviana** para planificar, escribir, revisar y
estudiar. Usa **lab1** para ejecutar Docker, GPU/CUDA, ML, compilaciones y
cualquier tarea larga o intensiva. La Dell no necesita copiar los datos ni
mantener esas cargas corriendo localmente.

## Empezar una sesión

1. En `HOY.md`, escribe un resultado y una acción concreta de 25 minutos.
2. Abre una terminal en la Dell y conéctate al servidor:

   ```bash
   ssh lab1       # en la red local
   ssh lab1-ts    # desde fuera de casa, por Tailscale
   ```

3. Para una sesión remota que pueda durar o desconectarse, usa tmux en `lab1`:

   ```bash
   tmux new-session -A -s producto
   ```

   Si se corta la conexión, vuelve a entrar con `ssh lab1-ts` y recupera la
   sesión con `tmux attach -t producto`.

4. Ejecuta el trabajo donde están los recursos:

   ```bash
   cd ~/dev/repos/mi-producto
   git pull --ff-only
   # Ejecuta aquí los comandos propios del proyecto: pruebas, Docker, ML, etc.
   ```

## Código y datos

- Mantén el código versionado con Git y usa el repositorio remoto como punto
  común entre la Dell y `lab1`. Edita en la Dell o directamente en `lab1`, pero
  haz `commit` y `push` antes de pasar a la otra máquina; luego ejecuta
  `git pull --ff-only` allí. Evita editar a la vez las dos copias.
- Mantén datasets grandes, cachés y resultados pesados en `lab1`; no los subas
  a Git ni los sincronices a la Dell sin necesidad. Usa `rsync` sobre SSH solo
  si necesitas mover archivos concretos.
- No guardes secretos en Git. Configura credenciales y archivos `.env` de forma
  local en el servidor y mantenlos fuera del repositorio.
- Para comprobar la carga en `lab1`, usa `nvidia-smi`, `docker ps` y
  `tmux ls`. Cierra los trabajos que ya terminaron en vez de dejar cómputo
  o servicios innecesarios activos.
- Genera el inventario en la Dell y en `lab1` para distinguir qué necesita
  estar activo en cada equipo. Con el repositorio clonado en ambos:

  ```bash
  ./scripts/workday_inventory.sh
  ssh lab1-ts 'cd ~/projects/workstation_setup && ./scripts/workday_inventory.sh'
  ```

## Cuándo usar Sunshine

Para comandos, desarrollo y trabajos largos, **SSH + tmux es el camino normal**:
usa menos recursos en la Dell y sobrevive a cortes de conexión. Usa
**Sunshine en `lab1` + Moonlight en la Dell** cuando necesites interactuar con
una aplicación gráfica que corre en el servidor, por ejemplo una GUI acelerada
por GPU. La conexión puede ir por LAN en casa o por Tailscale fuera de ella.

No expongas SSH, Docker ni los servicios de desarrollo directamente a Internet;
accede por la LAN o por la tailnet personal. La PC corporativa debe seguir fuera
de esa tailnet.

## Cierre del bloque

Guarda, confirma y publica el código, deja los datos pesados en `lab1`, anota en
`HOY.md` el resultado y la siguiente acción. Desconéctate con `exit`; los
procesos que necesitan seguir ejecutándose deben permanecer dentro de una
sesión tmux.
