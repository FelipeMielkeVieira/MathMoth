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
(Set-ExecutionPolicy -Scope Process -ExecutionPolicy RemoteSigned) ; (& d:\github\MathMoth\math-moth\.venv\Scripts\Activate.ps1)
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

## Como gerar e distribuir o Executável (.EXE)

Para que os jogadores não precisem ter o Python instalado, o backend foi adaptado para ser compilado em um único arquivo `.exe` (via PyInstaller). 

### 1. Gerando o Executável

Sempre que você fizer alterações na API (`app.py`), você precisa regerar o executável:

1. Abra o terminal em `math-moth/backend` e ative sua virtualenv.
2. Certifique-se de que a dependência obrigatória está instalada:
   ```powershell
   pip install python-multipart pyinstaller
   ```
3. Execute o comando de build:
   ```powershell
   pyinstaller --name mathmoth_backend --onefile --add-data "model;model" main.py
   ```
4. O arquivo gerado estará em `math-moth/backend/dist/mathmoth_backend.exe`.

> **Nota:** Durante o desenvolvimento (no Godot Editor), o próprio jogo já procurará o arquivo neste caminho (`backend/dist/`) automaticamente.

### 2. Exportando junto com o Jogo (Godot)

Quando você for liberar a versão final (Build) do jogo para o cliente, o Godot não embute executáveis externos automaticamente dentro do seu `.pck`. Você deve fazer isso manualmente:

1. Exporte o projeto pelo Godot (`Project -> Export...`) para uma pasta da sua escolha. Isso vai gerar os arquivos `MathMoth.exe` e `MathMoth.pck`.
2. Vá até `math-moth/backend/dist/` e **copie** o `mathmoth_backend.exe`.
3. **Cole** o arquivo `mathmoth_backend.exe` dentro da pasta onde você exportou o jogo (deixando-o na mesma pasta do `MathMoth.exe`).
4. Compacte tudo em um `.zip` e envie para o jogador.

Ao abrir o `MathMoth.exe`, o script `gameManager.gd` detectará o backend na mesma pasta, abrirá o servidor automaticamente, e encerrará a janela do servidor ao fechar o jogo.
