# Training outputs

The training scripts write the EfficientNet-B0 checkpoint, class labels, training history, cross-validation results, final test metrics, confusion-matrix CSV, and optional PNG here. This integrated Phase 5 package keeps the verified runtime checkpoint only at `backend/models/efficientnet_b0_best.pt` to avoid storing a duplicate; the reports and labels remain here for reference.
