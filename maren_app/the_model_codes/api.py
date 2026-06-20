from fastapi import FastAPI, HTTPException
from pydantic import BaseModel
import torch
import numpy as np
import os
import time
from net.st_gcn import Model
from typing import List

app = FastAPI(title="Pose Estimation ST-GCN API")

# Constants
MAX_FRAME = 300
NUM_JOINT = 33
WEIGHTS_PATH = "work_dir/my_dataset/ST_GCN/epoch20_model.pt"
bone_pairs = [
    (0,1),(1,2),(2,3),
    (12,14),(14,16),
    (11,13),(13,15),
    (11,12),(11,23),(12,24),
    (24,26),(26,28),
    (23,25),(25,27),
]

# Model Initialization
device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
model = Model(in_channels=6, num_class=8, edge_importance_weighting=True,
              graph_args={'layout': 'mediapipe', 'strategy': 'spatial'})

if os.path.exists(WEIGHTS_PATH):
    model.load_state_dict(torch.load(WEIGHTS_PATH, map_location=device))
    model.to(device)
    model.eval()
    print(f"Model loaded from {WEIGHTS_PATH}")
else:
    print(f"Warning: Model weights not found at {WEIGHTS_PATH}")

class KeypointFrame(BaseModel):
    x: float
    y: float
    z: float = 0.0

class PredictionRequest(BaseModel):
    sequence: List[List[KeypointFrame]] # [frames][joints]
    target_exercise: int # 1-8

def process_sequence(sequence_data):
    # sequence_data shape: (T, V, 2)
    T = len(sequence_data)
    V = NUM_JOINT
    C = 2
    
    # Convert to numpy
    data = np.zeros((T, V, C))
    for t in range(T):
        for v in range(V):
            data[t, v, 0] = sequence_data[t][v].x
            data[t, v, 1] = sequence_data[t][v].y

    # (T, V, C) to (C, T, V, M)
    data = np.transpose(data, (2, 0, 1))
    data = np.expand_dims(data, axis=-1)

    # centering (relative to shoulder center or hip)
    # in prepare_data.py it uses index 11 (L_SHOULDER)
    data = data - data[:, :, 11:12, :]

    C, T_actual, V, M = data.shape

    # padding/truncating to MAX_FRAME
    if T_actual < MAX_FRAME:
        pad = np.zeros((C, MAX_FRAME - T_actual, V, M))
        data = np.concatenate([data, pad], axis=1)
    else:
        data = data[:, :MAX_FRAME]

    # velocity
    velocity = np.zeros_like(data)
    velocity[:, 1:] = data[:, 1:] - data[:, :-1]

    # bone
    bone = np.zeros_like(data)
    for v1, v2 in bone_pairs:
        bone[:, :, v1, :] = data[:, :, v1, :] - data[:, :, v2, :]
        bone[:, :, v2, :] = data[:, :, v2, :] - data[:, :, v1, :]
  
    # merge to 6 channels 
    data = np.concatenate([data, velocity, bone], axis=0)
    
    return data # (6, 300, 33, 1)

@app.post("/predict")
async def predict(request: PredictionRequest):
    if not model:
        raise HTTPException(status_code=500, detail="Model not loaded")
    
    if len(request.sequence) < 10: # Minimum frames needed
        return {"status": "waiting", "message": "Need more frames"}

    try:
        input_data = process_sequence(request.sequence)
        input_tensor = torch.from_numpy(input_data).float().unsqueeze(0).to(device) # (1, 6, 300, 33, 1)

        with torch.no_grad():
            output = model(input_tensor)
            prediction = torch.argmax(output, dim=1).item()
            confidence = torch.softmax(output, dim=1)[0][prediction].item()

        # Class indexing might be 0-7, while exercises are 1-8
        # We need to match request.target_exercise (1-8) with prediction (0-7)
        is_correct = (prediction + 1) == request.target_exercise
        
        exercise_names = {
            1: "Knee Extension", 2: "Knee Flexion", 3: "Knee abduction",
            4: "Straight Leg Raise", 5: "Cat Stretch", 6: "Child's Pose",
            7: "Pelvic Tilt", 8: "Knee to Chest Stretch"
        }

        print(f"[PREDICT] Input: {len(request.sequence)} frames, target={request.target_exercise}")
        print(f"[PREDICT] Output: pred={prediction+1} ({exercise_names.get(prediction+1, '?')}), "
              f"correct={is_correct}, confidence={confidence:.3f}")
        return {
            "prediction": prediction + 1,
            "prediction_name": exercise_names.get(prediction + 1, "Unknown"),
            "is_correct": is_correct,
            "confidence": confidence,
            "status": "success"
        }
    except Exception as e:
        print(f"[ERROR] Prediction failed: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/")
async def root():
    return {"message": "ST-GCN API is running"}


if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)