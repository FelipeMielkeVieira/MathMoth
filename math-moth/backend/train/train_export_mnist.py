import os

import torch
import torch.nn as nn
import torch.optim as optim
from torchvision import datasets, transforms
from torch.utils.data import DataLoader, random_split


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


def train(epochs=5, batch_size=128, lr=1e-3, device='cpu', patience=10):
    os.makedirs(MODEL_DIR, exist_ok=True)
    
    # Data augmentation apenas para treino
    train_transform = transforms.Compose([
        transforms.RandomRotation(10),
        transforms.RandomAffine(0, shear=10, scale=(0.9, 1.1)),
        transforms.ToTensor(),
        transforms.Normalize((0.1307,), (0.3081,)),
    ])
    
    # Sem augmentação para validação e teste
    val_transform = transforms.Compose([
        transforms.ToTensor(),
        transforms.Normalize((0.1307,), (0.3081,)),
    ])
    
    # Carregar dataset completo
    full_ds = datasets.MNIST(DATA_DIR, train=True, download=True, transform=train_transform)
    test_ds = datasets.MNIST(DATA_DIR, train=False, download=True, transform=val_transform)
    
    # Split train/validation (80/20)
    train_size = int(0.8 * len(full_ds))
    val_size = len(full_ds) - train_size
    train_ds, val_ds = random_split(full_ds, [train_size, val_size])
    
    # Mudar transform de validação após split
    val_ds.dataset.transform = val_transform
    
    train_loader = DataLoader(train_ds, batch_size=batch_size, shuffle=True, num_workers=2)
    val_loader = DataLoader(val_ds, batch_size=batch_size, shuffle=False, num_workers=2)
    test_loader = DataLoader(test_ds, batch_size=batch_size, shuffle=False, num_workers=2)

    model = SimpleCNN().to(device)
    opt = optim.Adam(model.parameters(), lr=lr)
    loss_fn = nn.CrossEntropyLoss()
    
    best_val_acc = 0.0
    epochs_without_improvement = 0
    best_model_path = os.path.join(MODEL_DIR, 'digit_mnist_best.pt')

    print(f'Starting training with {len(train_ds)} train, {len(val_ds)} val, {len(test_ds)} test samples')
    print(f'Early stopping patience: {patience} epochs\n')

    for epoch in range(epochs):
        # ===== TRAIN LOOP =====
        model.train()
        train_loss = 0.0
        for xb, yb in train_loader:
            xb, yb = xb.to(device), yb.to(device)
            opt.zero_grad()
            out = model(xb)
            loss = loss_fn(out, yb)
            loss.backward()
            opt.step()
            train_loss += loss.item() * xb.size(0)
        
        train_loss /= len(train_ds)
        
        # ===== VALIDATION LOOP =====
        model.eval()
        val_loss = 0.0
        val_correct = 0
        with torch.no_grad():
            for xb, yb in val_loader:
                xb, yb = xb.to(device), yb.to(device)
                out = model(xb)
                loss = loss_fn(out, yb)
                val_loss += loss.item() * xb.size(0)
                val_correct += (out.argmax(1) == yb).sum().item()
        
        val_loss /= len(val_ds)
        val_acc = val_correct / len(val_ds)
        
        # ===== EARLY STOPPING =====
        if val_acc > best_val_acc:
            best_val_acc = val_acc
            epochs_without_improvement = 0
            torch.save(model.state_dict(), best_model_path)
            print(f'✓ Epoch {epoch + 1}/{epochs} | Train Loss: {train_loss:.4f} | Val Loss: {val_loss:.4f} | Val Acc: {val_acc:.4f} [BEST]')
        else:
            epochs_without_improvement += 1
            status = f'Epoch {epoch + 1}/{epochs} | Train Loss: {train_loss:.4f} | Val Loss: {val_loss:.4f} | Val Acc: {val_acc:.4f}'
            if epochs_without_improvement < patience:
                print(f'  {status} ({epochs_without_improvement}/{patience})')
            else:
                print(f'✗ {status} (EARLY STOP)')
                break
    
    print(f'\nBest validation accuracy: {best_val_acc:.4f}')
    
    # ===== TEST SET EVALUATION =====
    model.load_state_dict(torch.load(best_model_path, weights_only=True))
    model.eval()
    test_correct = 0
    with torch.no_grad():
        for xb, yb in test_loader:
            xb, yb = xb.to(device), yb.to(device)
            out = model(xb)
            test_correct += (out.argmax(1) == yb).sum().item()
    
    test_acc = test_correct / len(test_ds)
    print(f'Test accuracy: {test_acc:.4f}\n')
    
    # ===== EXPORT =====
    model.eval()
    dummy = torch.randn(1, 1, 28, 28, device=device)
    onnx_path = os.path.join(MODEL_DIR, 'digit_mnist.onnx')
    pt_path = os.path.join(MODEL_DIR, 'digit_mnist.pt')
    torch.save(model.state_dict(), pt_path)
    print('Saved PyTorch checkpoint to', pt_path)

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
        return
    except Exception as exc2:
        print('Traced ONNX export also failed with:', exc2)
        print('Keeping PyTorch checkpoint; please convert to ONNX externally if needed.')


if __name__ == '__main__':
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument('--epochs', type=int, default=100, help='Maximum number of epochs')
    parser.add_argument('--batch-size', type=int, default=64, help='Batch size')
    parser.add_argument('--lr', type=float, default=5e-4, help='Learning rate')
    parser.add_argument('--patience', type=int, default=10, help='Early stopping patience')
    parser.add_argument('--device', default='cpu', help='Device (cpu or cuda)')
    args = parser.parse_args()
    train(epochs=args.epochs, batch_size=args.batch_size, lr=args.lr, device=args.device, patience=args.patience)
