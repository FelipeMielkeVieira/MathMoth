# Backend

Este diretório contém apenas o que é necessário para rodar a API e os recursos de treino/validação separados por pasta.

## Estrutura

- `app.py`: API FastAPI que carrega o modelo ONNX.
- `model/`: arquivos do modelo em produção.
- `train/`: scripts para treinar e exportar modelos, mais o dataset do MNIST.
- `tests/`: scripts de teste e validação.
- `debug/`: utilitários de depuração local.
- `requirements.txt`: dependências da API e do treino.

## Instalação

1. Abra um terminal em `math-moth/backend`.
2. Crie e ative um ambiente virtual:

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
```

3. Instale as dependências:

```powershell
python -m pip install --upgrade pip
pip install -r requirements.txt
```

Se você for usar OCR local com Tesseract, instale também o binário do Tesseract no Windows e deixe-o no `PATH`.

## Rodar a API

```powershell
uvicorn app:app --host 127.0.0.1 --port 8000 --reload
```

A API passa a carregar o modelo de `model/digit_mnist.onnx`.

## Treinar e exportar o modelo

O script principal de treino fica em `train/train_export_mnist.py`.

Exemplo:

```powershell
python train\train_export_mnist.py --epochs 50 --batch-size 128 --lr 5e-4
```

Esse script:

1. baixa o MNIST se necessário,
2. treina a CNN,
3. salva o checkpoint PyTorch,
4. exporta o modelo ONNX.

Depois de treinar, o script grava o `.onnx` e o `.pt` diretamente em `model/`.

## Observações

- Os scripts em `tests/` podem ser usados para validar o endpoint localmente.
- Os utilitários em `debug/` ajudam a investigar problemas de exportação e OCR.

## Gerar a API para distribuição

A API é um programa separado do jogo. O PyInstaller reúne o Python, as
dependências e o modelo em um executável, para que o jogador não precise
instalar Python. Ele **não faz compilação cruzada**: gere a versão Windows no
Windows, a Linux no Linux e a macOS no macOS, usando Python e dependências da
arquitetura de destino. Uma máquina virtual ou CI com o sistema de destino
também pode ser usada. Gere novamente após mudar a API, as dependências ou o
modelo.

Os comandos abaixo são executados na pasta `math-moth/backend`, com o código do
projeto e um Python compatível instalados. No Linux, pode ser necessário
instalar o pacote de suporte a `venv` da distribuição.

### Windows (PowerShell)

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt python-multipart pyinstaller
python -m PyInstaller --name mathmoth_backend --onefile --add-data "model;model" main.py
```

Resultado: `dist\mathmoth_backend.exe`.

### Linux e macOS (Terminal)

Execute estes comandos em **cada sistema**:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install -r requirements.txt python-multipart pyinstaller
python -m PyInstaller --name mathmoth_backend --onefile --add-data "model:model" main.py
```

Resultado: `dist/mathmoth_backend`. Use um ambiente virtual novo em cada
sistema e arquitetura; não copie a `.venv` entre eles. O preset Linux do jogo
é x86_64. O preset macOS é universal, mas isso não torna o backend universal:
gere e distribua um backend compatível com o Mac de destino (Intel x86_64 ou
Apple Silicon arm64), ou prepare e teste separadamente um backend universal.

### Testar a API

Execute o arquivo gerado diretamente no terminal. Em outro terminal, execute
`curl http://127.0.0.1:8000/health`; a resposta deve ser `{"status":"ok"}`.
Depois encerre o processo com Ctrl+C antes de abrir o jogo. Se a porta 8000
estiver em uso, libere-a antes do teste.

O health check não testa o reconhecimento: teste também uma resposta desenhada
no jogo exportado. O modelo ONNX é incluído com `--add-data`; o fallback
Tesseract, se necessário, exige o executável Tesseract e seus dados instalados
no sistema. `pytesseract` sozinho não os inclui. Teste em um computador limpo
para descobrir dependências ausentes.

## Exportar e distribuir o jogo

Instale os templates no Godot em **Editor > Manage Export Templates** e use
**Project > Export**. Os presets incluem os arquivos JSON das fases. No editor,
o jogo procura a API em `backend/dist/`; no jogo exportado, procura no mesmo
diretório do executável do jogo.

### Windows e Linux

Exporte o preset correspondente e copie o executável da API compatível para
a mesma pasta do executável do jogo. No Linux, dê permissão de execução ao
jogo e à API, por exemplo `chmod +x MathMoth.x86_64 mathmoth_backend`.
Distribua os arquivos juntos em um arquivo compactado que preserve as
permissões. Se houver um arquivo `.pck` separado, distribua-o também.

### macOS

1. Ao exportar no Windows, escolha `.zip`: exportar `.app` diretamente do
   Windows pode perder permissões de execução. Extraia o ZIP em um Mac.
2. No Mac, copie `dist/mathmoth_backend` para
   `MathMoth.app/Contents/MacOS/`, ao lado do executável Godot. Garanta que o
   backend seja compatível com a arquitetura do Mac.
3. Adicionar a API altera o bundle e invalida sua assinatura. Para um teste
   local com assinatura ad-hoc, execute no diretório que contém o aplicativo:

   ```sh
   chmod +x "MathMoth.app/Contents/MacOS/mathmoth_backend"
   codesign --force --deep --sign - "MathMoth.app"
   ```

4. Teste no Mac. Um aplicativo não notarizado pode ser bloqueado pelo
   Gatekeeper; para um teste de um aplicativo confiável, use **Ajustes do
   Sistema > Privacidade e Segurança > Abrir Mesmo Assim**. Para distribuir,
   assine todos os componentes e o aplicativo final com Developer ID e
   notarize o bundle completo. Consulte a
   [documentação de exportação macOS do Godot](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_macos.html).

O jogo inicia a API automaticamente. Se o arquivo não for encontrado ou o
processo não puder ser iniciado, o jogo usa digitação. Criar o processo não
garante que o servidor já esteja pronto ou que continue funcionando; verifique
o health check e o reconhecimento ao testar cada pacote.
