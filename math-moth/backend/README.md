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
# Com early stopping (recomendado)
python train_export_mnist.py --epochs 100 --batch-size 64 --lr 5e-4 --patience 10

# Mais paciente (espera 20 épocas sem melhora)
python train_export_mnist.py --epochs 100 --batch-size 64 --lr 5e-4 --patience 20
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
