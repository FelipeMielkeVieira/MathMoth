import torch
import torch.nn as nn
import torch.optim as optim
from torchvision import datasets, transforms
from torch.utils.data import DataLoader
import onnx
import os

class SimpleCNN(nn.Module):
    def __init__(self):
        super().__init__()
        self.net = nn.Sequential(
            nn.Conv2d(1, 16, 3, 1), nn.ReLU(),
            nn.MaxPool2d(2),
            nn.Conv2d(16, 32, 3, 1), nn.ReLU(),
            nn.MaxPool2d(2),
            nn.Flatten(),
            nn.Linear(32*5*5, 128), nn.ReLU(),
            nn.Linear(128, 10)
        )
    def forward(self, x):
        return self.net(x)


def train(epochs=5, batch_size=128, lr=1e-3, device='cpu'):
    transform = transforms.Compose([
        transforms.RandomRotation(10),
        transforms.RandomAffine(0, shear=10, scale=(0.9,1.1)),
        transforms.ToTensor(),
        transforms.Normalize((0.1307,), (0.3081,))
    ])
    train_ds = datasets.MNIST('.', train=True, download=True, transform=transform)
    loader = DataLoader(train_ds, batch_size=batch_size, shuffle=True, num_workers=2)

    model = SimpleCNN().to(device)
    opt = optim.Adam(model.parameters(), lr=lr)
    loss_fn = nn.CrossEntropyLoss()

    model.train()
    for epoch in range(epochs):
        total_loss = 0.0
        for xb, yb in loader:
            xb, yb = xb.to(device), yb.to(device)
            opt.zero_grad()
            out = model(xb)
            loss = loss_fn(out, yb)
            loss.backward()
            opt.step()
            total_loss += loss.item() * xb.size(0)
        print(f'Epoch {epoch+1}/{epochs} loss={total_loss/len(loader.dataset):.4f}')

    # export to ONNX
    model.eval()
    dummy = torch.randn(1,1,28,28, device=device)
    onnx_path = os.path.join(os.path.dirname(__file__), 'digit_mnist.onnx')
    # Save PyTorch checkpoint first (always useful)
    pt_path = os.path.join(os.path.dirname(__file__), 'digit_mnist.pt')
    torch.save(model.state_dict(), pt_path)
    print('Saved PyTorch checkpoint to', pt_path)

    # Try standard ONNX export first
    try:
        torch.onnx.export(
            model,
            dummy,
            onnx_path,
            export_params=True,
            opset_version=18,
            do_constant_folding=True,
            input_names=['input'],
            output_names=['output'],
        )
        print('Exported ONNX to', onnx_path)
        return
    except Exception as exc:
        print('Standard ONNX export failed with:', exc)

    # Fallback: try exporting from a traced/scripted module which sometimes
    # avoids external-data issues in the exporter pipeline
    try:
        traced = torch.jit.trace(model.cpu(), dummy.cpu())
        alt_onnx = os.path.join(os.path.dirname(__file__), 'digit_mnist_traced.onnx')
        torch.onnx.export(
            traced,
            dummy,
            alt_onnx,
            export_params=True,
            opset_version=18,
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
    parser.add_argument('--epochs', type=int, default=5)
    parser.add_argument('--batch-size', type=int, default=128)
    parser.add_argument('--lr', type=float, default=1e-3)
    parser.add_argument('--device', default='cpu')
    args = parser.parse_args()
    train(epochs=args.epochs, batch_size=args.batch_size, lr=args.lr, device=args.device)
