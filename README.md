# reckoning-nanocode

Nanocode is a small terminal coding agent backed by a running Reckoning HTTP server.

It is a standalone Java 17 application. Its Reckoning dependency is the published
`io.teknek.reckoning:client` Maven artifact; it does not depend on the Reckoning
inference engine modules.

![reckoning-nanocode terminal screenshot](nanocode_large.png)

## Build

```sh
mvn -DskipTests package
```

This produces the regular jar, sources, Javadocs, and the existing shaded `all`
classifier jar. The shaded jar is retained for compatibility while the standalone
repository is established.

Run the shaded jar with:

```sh
java -jar target/reckoning-nanocode-*-all.jar --config config-qwen3-4b-jq4.json
```

## Connect To Reckoning

Nanocode connects to a separately running Reckoning HTTP server. Nanocode does
not start or configure the server.

Start the packaged Reckoning Spring Boot application from the Reckoning web
release or checkout. These JVM options are required for the tensor runtime, and
the KV prefix cache avoids recomputing repeated prompt prefixes:

```sh
mkdir -p "$HOME/.reckoning/kv-cache"

java \
  -XX:+UnlockDiagnosticVMOptions \
  -XX:+AlignVector \
  -XX:-UseCompactObjectHeaders \
  -XX:+UseStringDeduplication \
  --add-modules=jdk.incubator.vector \
  --add-opens=java.base/java.nio=ALL-UNNAMED \
  --enable-native-access=ALL-UNNAMED \
  --sun-misc-unsafe-memory-access=allow \
  -Xmx8G \
  -Dserver.port=8085 \
  -Dreckoning.kv.disk-dir="$HOME/.reckoning/kv-cache" \
  -Dreckoning.kv.prefix.max-tokens=8192 \
  -Dreckoning.kv.prefix.checkpoint-policy=START_AND_END \
  -Dreckoning.kv.prefix.max-checkpoints=12 \
  -Dreckoning.kv.prefix.compression=NONE \
  -Dreckoning.kv.context-rows-per-page-target=32 \
  -jar web/target/web-0.0.18-SNAPSHOT-exec.jar
```

With the server running, use Reckoning's `reckoning.sh` CLI to fetch and serve a
model. Run these commands from a Reckoning checkout:

```sh
./reckoning.sh fetch OWNER MODEL
./reckoning.sh serve OWNER MODEL --type TYPE --config CONFIG_FILE
```

For the Qwen3 4B example, run:

```sh
./reckoning.sh fetch edwardcapriolo Qwen3-4B-JQ4 \
  --endpoint http://localhost:8085
./reckoning.sh serve edwardcapriolo Qwen3-4B-JQ4 \
  --type GENERATION \
  --endpoint http://localhost:8085
```

The CLI uses `http://localhost:8080` by default; these commands use the server
port above. Set the same server URL and served model in
`config-qwen3-4b-jq4.json`, then start nanocode:

```sh
sh run_qwen3_4b_client.sh
```

The client launcher is the only runtime script kept in this repository.

## Configuration

Nanocode accepts one runtime switch:

```sh
java -jar target/reckoning-nanocode-*-all.jar --config FILE
```

Configuration files are plain JSON. The checked-in example contains:

```json
{
  "baseUrl": "http://localhost:8085",
  "model": "Qwen3-4B-JQ4",
  "maxTokens": 512,
  "maxToolResultChars": 2000,
  "maxToolRounds": 3,
  "temperature": 0.0,
  "toolsEnabled": true,
  "allowRiskyTools": false,
  "streamEnabled": true,
  "javaSandboxImage": "eclipse-temurin:25-jdk",
  "enableThinking": true
}
```

The tools are `read`, `write`, `edit`, `glob`, `grep`, `web_fetch`, and
`java_sandbox`. Risky shell execution is disabled unless explicitly enabled.

During a REPL session, mutable settings can be changed with `/config`:

```text
/config get rounds
/config set rounds 3
/config get thinking
/config set thinking off
```

## Java Sandbox

`java_sandbox` runs one-shot Java commands in a Testcontainers container with
network disabled by default. It accepts files, copies them into `/workspace`,
runs either a single Java file or Maven tests, and returns structured JSON with
`exitCode`, `stdout`, `stderr`, `timedOut`, and `durationMs`.

## Publishing

The `release-central` profile signs artifacts with GPG and uses the Sonatype
Central Publishing Maven plugin. Configure the `central` server credentials and
GPG environment before publishing.
