import os
from time import perf_counter

import torch
import torch.nn as nn
import torch.optim as optim
from torchvision import datasets, transforms
from torch.utils.data import DataLoader


BASE_DIR = os.path.dirname(os.path.dirname(__file__))
MODEL_DIR = os.path.join(BASE_DIR, 'model')
DATA_DIR = os.path.join(os.path.dirname(__file__), 'MNIST')


class SimpleCNN(nn.Module):
    def __init__(self):
        super().__init__()
        self.net = nn.Sequential(
            nn.Conv2d(1, 16, 3, 1), nn.ReLU(),
            nn.MaxPool2d(2),
            nn.Conv2d(16, 32, 3, 1), nn.ReLU(),
            nn.MaxPool2d(2),
            nn.Flatten(),
            nn.Linear(32 * 5 * 5, 128), nn.ReLU(),
            nn.Linear(128, 10),
        )

    def forward(self, x):
        return self.net(x)


def train(epochs=5, batch_size=128, lr=1e-3, device='cpu'):
    os.makedirs(MODEL_DIR, exist_ok=True)
    transform = transforms.Compose([
        transforms.RandomRotation(10),
        transforms.RandomAffine(0, shear=10, scale=(0.9, 1.1)),
        transforms.ToTensor(),
        transforms.Normalize((0.1307,), (0.3081,)),
    ])
    train_ds = datasets.MNIST(DATA_DIR, train=True, download=True, transform=transform)
    loader = DataLoader(train_ds, batch_size=batch_size, shuffle=True, num_workers=2)

    model = SimpleCNN().to(device)
    opt = optim.Adam(model.parameters(), lr=lr)
    loss_fn = nn.CrossEntropyLoss()

    total_start = perf_counter()
    print(
        f"Starting training: epochs={epochs}, batch_size={batch_size}, lr={lr}, device={device}, "
        f"samples={len(train_ds)}, batches_per_epoch={len(loader)}"
    )

    model.train()
    last_epoch_loss = 0.0
    last_epoch_acc = 0.0
    for epoch in range(epochs):
        epoch_start = perf_counter()
        total_loss = 0.0
        total_correct = 0
        total_samples = 0
        batch_start = perf_counter()
        log_interval = max(1, len(loader) // 10)

        for batch_num, (xb, yb) in enumerate(loader, start=1):
            xb, yb = xb.to(device), yb.to(device)
            opt.zero_grad()
            out = model(xb)
            loss = loss_fn(out, yb)
            loss.backward()
            opt.step()

            batch_size_actual = xb.size(0)
            predictions = out.argmax(dim=1)
            batch_correct = (predictions == yb).sum().item()

            total_loss += loss.item() * xb.size(0)
            total_correct += batch_correct
            total_samples += batch_size_actual

            if batch_num % log_interval == 0 or batch_num == len(loader):
                elapsed = perf_counter() - batch_start
                progress = batch_num / len(loader)
                print(
                    f"  epoch {epoch + 1}/{epochs} | batch {batch_num:>4}/{len(loader)} "
                    f"({progress:>6.1%}) | batch_loss={loss.item():.4f} | "
                    f"batch_acc={batch_correct / batch_size_actual:.1%} | elapsed={elapsed:.1f}s"
                )
                batch_start = perf_counter()

        epoch_loss = total_loss / len(loader.dataset)
        epoch_acc = total_correct / total_samples if total_samples else 0.0
        epoch_time = perf_counter() - epoch_start
        last_epoch_loss = epoch_loss
        last_epoch_acc = epoch_acc
        print(
            f"Epoch {epoch + 1}/{epochs} complete | loss={epoch_loss:.4f} | "
            f"acc={epoch_acc:.2%} | time={epoch_time:.1f}s"
        )

    model.eval()
    dummy = torch.randn(1, 1, 28, 28, device=device)
    onnx_path = os.path.join(MODEL_DIR, 'digit_mnist.onnx')
    pt_path = os.path.join(MODEL_DIR, 'digit_mnist.pt')
    torch.save(model.state_dict(), pt_path)
    print('Saved PyTorch checkpoint to', pt_path)

    def print_final_summary(exported_path: str | None = None) -> None:
        total_time = perf_counter() - total_start
        print(
            f"Training finished | epochs={epochs} | last_loss={last_epoch_loss:.4f} | "
            f"last_acc={last_epoch_acc:.2%} | total_time={total_time:.1f}s"
        )
        if exported_path is not None:
            print(f"Artifacts ready | checkpoint={pt_path} | onnx={exported_path}")
        else:
            print(f"Artifacts ready | checkpoint={pt_path}")

    try:
        torch.onnx.export(
            model,
            dummy,
            onnx_path,
            export_params=True,
            opset_version=18,
            dynamo=False,
            do_constant_folding=True,
            input_names=['input'],
            output_names=['output'],
        )
        print('Exported ONNX to', onnx_path)
        print_final_summary(onnx_path)
        return
    except Exception as exc:
        print('Standard ONNX export failed with:', exc)

    try:
        traced = torch.jit.trace(model.cpu(), dummy.cpu())
        alt_onnx = os.path.join(MODEL_DIR, 'digit_mnist_traced.onnx')
        torch.onnx.export(
            traced,
            dummy,
            alt_onnx,
            export_params=True,
            opset_version=18,
            dynamo=False,
            do_constant_folding=True,
            input_names=['input'],
            output_names=['output'],
        )
        print('Exported traced ONNX to', alt_onnx)
        print_final_summary(alt_onnx)
        return
    except Exception as exc2:
        print('Traced ONNX export also failed with:', exc2)
        print('Keeping PyTorch checkpoint; please convert to ONNX externally if needed.')
        print_final_summary(None)


if __name__ == '__main__':
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument('--epochs', type=int, default=5)
    parser.add_argument('--batch-size', type=int, default=128)
    parser.add_argument('--lr', type=float, default=1e-3)
    parser.add_argument('--device', default='cpu')
    args = parser.parse_args()
    train(epochs=args.epochs, batch_size=args.batch_size, lr=args.lr, device=args.device)
