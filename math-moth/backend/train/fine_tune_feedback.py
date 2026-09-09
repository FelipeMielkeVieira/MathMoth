"""fine_tune_feedback.py — Fine-tune the MNIST digit model with player feedback.

Usage (run from the backend/ directory):
    python train/fine_tune_feedback.py

What it does:
1. Loads player-corrected images from backend/feedback_data/<digit>/
2. Mixes them with a random subset of MNIST to avoid forgetting other digits
3. Fine-tunes the existing PyTorch checkpoint with a low learning rate
4. Re-exports digit_mnist.onnx (replaces the current model — restart the API after)

Requirements: torch, torchvision, Pillow (already in requirements.txt)
"""

from __future__ import annotations

import os
import sys
import argparse
from pathlib import Path

import torch
import torch.nn as nn
import torch.optim as optim
from torch.utils.data import DataLoader, Dataset, ConcatDataset, random_split
from torchvision import datasets, transforms
from PIL import Image

# ── Paths ──────────────────────────────────────────────────────────────────────
BASE_DIR = Path(__file__).resolve().parent.parent          # backend/
MODEL_DIR = BASE_DIR / "model"
FEEDBACK_DIR = BASE_DIR / "feedback_data"
MNIST_DIR = Path(__file__).parent / "MNIST"

CHECKPOINT_PT = MODEL_DIR / "digit_mnist_best.pt"
OUTPUT_PT     = MODEL_DIR / "digit_mnist_best.pt"          # overwrite best
OUTPUT_ONNX   = MODEL_DIR / "digit_mnist.onnx"

# ── Normalisation (must match training) ────────────────────────────────────────
MEAN, STD = 0.1307, 0.3081

TRANSFORM = transforms.Compose([
    transforms.Grayscale(),
    transforms.Resize((28, 28)),
    transforms.ToTensor(),
    transforms.Normalize((MEAN,), (STD,)),
])

AUGMENT_TRANSFORM = transforms.Compose([
    transforms.Grayscale(),
    transforms.Resize((28, 28)),
    transforms.RandomRotation(10),
    transforms.RandomAffine(0, shear=5, scale=(0.9, 1.1)),
    transforms.ToTensor(),
    transforms.Normalize((MEAN,), (STD,)),
])


# ── Model (must match train_export_mnist.py) ───────────────────────────────────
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


# ── Feedback dataset ───────────────────────────────────────────────────────────
class FeedbackDataset(Dataset):
    """Loads images from feedback_data/<digit>/ folders."""

    def __init__(self, feedback_dir: Path, augment: bool = True):
        self.samples: list[tuple[Path, int]] = []
        self.transform = AUGMENT_TRANSFORM if augment else TRANSFORM

        if not feedback_dir.exists():
            print(f"[WARNING] No feedback directory found at {feedback_dir}")
            return

        for label_dir in sorted(feedback_dir.iterdir()):
            if not label_dir.is_dir():
                continue
            try:
                label = int(label_dir.name)
            except ValueError:
                continue
            for img_path in sorted(label_dir.glob("*.png")):
                self.samples.append((img_path, label))

        print(f"[feedback] Loaded {len(self.samples)} corrected samples from {feedback_dir}")

    def __len__(self) -> int:
        return len(self.samples)

    def __getitem__(self, idx: int):
        img_path, label = self.samples[idx]
        img = Image.open(img_path).convert("L")
        return self.transform(img), label


# ── Main ───────────────────────────────────────────────────────────────────────
def fine_tune(
    epochs: int = 20,
    batch_size: int = 32,
    lr: float = 1e-4,
    device: str = "cpu",
    mnist_ratio: int = 5,
    patience: int = 5,
) -> None:
    device_obj = torch.device(device)

    # ── Load feedback ──────────────────────────────────────────────────────────
    feedback_ds = FeedbackDataset(FEEDBACK_DIR, augment=True)
    if len(feedback_ds) == 0:
        print("[ERROR] No feedback samples found. Play the game and correct some predictions first.")
        sys.exit(1)

    n_feedback = len(feedback_ds)
    n_mnist = n_feedback * mnist_ratio
    print(f"[info] {n_feedback} feedback samples -> drawing {n_mnist} MNIST samples to balance")

    # ── Load MNIST subset ──────────────────────────────────────────────────────
    mnist_full = datasets.MNIST(str(MNIST_DIR), train=True, download=True, transform=AUGMENT_TRANSFORM)
    indices = torch.randperm(len(mnist_full))[:n_mnist]
    mnist_subset = torch.utils.data.Subset(mnist_full, indices.tolist())

    # ── Combined dataset with 80/20 split ─────────────────────────────────────
    combined = ConcatDataset([feedback_ds, mnist_subset])
    train_size = int(0.8 * len(combined))
    val_size   = len(combined) - train_size
    train_ds, val_ds = random_split(combined, [train_size, val_size])

    train_loader = DataLoader(train_ds, batch_size=batch_size, shuffle=True)
    val_loader   = DataLoader(val_ds,   batch_size=batch_size, shuffle=False)

    # ── Model ─────────────────────────────────────────────────────────────────
    model = SimpleCNN().to(device_obj)
    if CHECKPOINT_PT.exists():
        model.load_state_dict(torch.load(CHECKPOINT_PT, map_location=device_obj, weights_only=True))
        print(f"[info] Loaded checkpoint: {CHECKPOINT_PT}")
    else:
        print(f"[WARNING] Checkpoint not found at {CHECKPOINT_PT}; starting from scratch")

    opt     = optim.Adam(model.parameters(), lr=lr)
    loss_fn = nn.CrossEntropyLoss()

    best_val_acc = 0.0
    no_improve   = 0

    print(f"\nFine-tuning for up to {epochs} epochs (patience={patience}, lr={lr})\n")

    for epoch in range(epochs):
        model.train()
        train_loss = 0.0
        for xb, yb in train_loader:
            xb, yb = xb.to(device_obj), yb.to(device_obj)
            opt.zero_grad()
            loss = loss_fn(model(xb), yb)
            loss.backward()
            opt.step()
            train_loss += loss.item() * xb.size(0)
        train_loss /= len(train_ds)

        model.eval()
        val_correct = 0
        with torch.no_grad():
            for xb, yb in val_loader:
                xb, yb = xb.to(device_obj), yb.to(device_obj)
                val_correct += (model(xb).argmax(1) == yb).sum().item()
        val_acc = val_correct / len(val_ds)

        if val_acc > best_val_acc:
            best_val_acc = val_acc
            no_improve   = 0
            torch.save(model.state_dict(), OUTPUT_PT)
            print(f"  Epoch {epoch+1}/{epochs} | Loss: {train_loss:.4f} | Val Acc: {val_acc:.4f} [BEST]")
        else:
            no_improve += 1
            print(f"  Epoch {epoch+1}/{epochs} | Loss: {train_loss:.4f} | Val Acc: {val_acc:.4f} ({no_improve}/{patience})")
            if no_improve >= patience:
                print("  Early stopping.")
                break

    # ── Export ONNX ────────────────────────────────────────────────────────────
    model.load_state_dict(torch.load(OUTPUT_PT, map_location=device_obj, weights_only=True))
    model.eval()
    dummy = torch.randn(1, 1, 28, 28, device=device_obj)

    torch.onnx.export(
        model, dummy, str(OUTPUT_ONNX),
        export_params=True,
        opset_version=18,
        dynamo=False,
        do_constant_folding=True,
        input_names=["input"],
        output_names=["output"],
    )
    print(f"\nExported updated model to {OUTPUT_ONNX}")
    print("Restart the API server to load the new model.")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Fine-tune digit model with player feedback")
    parser.add_argument("--epochs",      type=int,   default=20)
    parser.add_argument("--batch-size",  type=int,   default=32)
    parser.add_argument("--lr",          type=float, default=1e-4)
    parser.add_argument("--device",      default="cpu")
    parser.add_argument("--mnist-ratio", type=int,   default=5,
                        help="MNIST samples per feedback sample (prevents catastrophic forgetting)")
    parser.add_argument("--patience",    type=int,   default=5)
    args = parser.parse_args()

    fine_tune(
        epochs=args.epochs,
        batch_size=args.batch_size,
        lr=args.lr,
        device=args.device,
        mnist_ratio=args.mnist_ratio,
        patience=args.patience,
    )
