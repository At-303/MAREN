import cv2
import numpy as np
import torch
import mediapipe as mp
import os
import time
import threading
from collections import Counter
from net.st_gcn import Model

# Angle calculation
def calculate_angle(a, b, c):
    a, b, c = np.array(a), np.array(b), np.array(c)
    ba, bc = a - b, c - b
    norm_ba, norm_bc = np.linalg.norm(ba), np.linalg.norm(bc)
    if norm_ba == 0 or norm_bc == 0: return 0
    cosine = np.clip(np.dot(ba, bc) / (norm_ba * norm_bc), -1.0, 1.0)
    return np.degrees(np.arccos(cosine))

# Audio alert function
last_speak_time = 0
def speak(text):
    global last_speak_time
    current_time = time.time()
    if current_time - last_speak_time > 4:
        def _speak():
            if os.name == 'posix':
                os.system(f'say "{text}" &')
            else:
                try:
                    import pyttsx3
                    engine = pyttsx3.init()
                    engine.say(text)
                    engine.runAndWait()
                except:
                    print(f"🔊 AUDIO: {text}")
        threading.Thread(target=_speak, daemon=True).start()
        last_speak_time = current_time

# Exercise data
exercise_thresholds = {
    "1": {"name": "Seated Leg Raise", "joint": "R_Knee", "min": 160, "max": 180},
    "2": {"name": "Supported Leg Raise", "joint": "R_Knee", "min": 150, "max": 180},
    "3": {"name": "Lying Leg Raise", "joint": "R_Hip", "min": 140, "max": 170},
    "4": {"name": "Knee Bend (Lying)", "joint": "R_Knee", "min": 30, "max": 90},
    "5": {"name": "Seated Arms Raise", "joint": "R_Shoulder", "min": 150, "max": 180},
    "6": {"name": "Standing Arms Open/Close", "joint": "R_Shoulder", "min": 40, "max": 160},
    "7": {"name": "Rubber Band Stretch", "joint": "R_Elbow", "min": 80, "max": 110},
    "8": {"name": "Pendulum Rotation", "joint": "R_Shoulder", "min": 20, "max": 60},
}


# Terminal Inputs
print("\n" + "="*40)
print(" Physical Therapy Session Manager ")
print("="*40)
for k, v in exercise_thresholds.items():
    print(f"{k}: {v['name']}")

ex_choice = input("\nSelect Exercise Number (1-8): ")
selected_info = exercise_thresholds.get(ex_choice, exercise_thresholds["1"])

USER_SETS = int(input("Enter Number of Sets: "))
USER_REPS = int(input("Enter Number of Repetitions: "))
USER_HOLD = int(input("Enter Hold Time (seconds): "))

# Model Initialization
WEIGHTS_PATH = "work_dir/my_dataset/ST_GCN/epoch20_model.pt"
stgcn_model = Model(in_channels=6, num_class=8, edge_importance_weighting=True,
                    graph_args={'layout': 'mediapipe', 'strategy': 'spatial'})
if os.path.exists(WEIGHTS_PATH):
    stgcn_model.load_state_dict(torch.load(WEIGHTS_PATH, map_location='cpu'))
    stgcn_model.eval()

mp_pose = mp.solutions.pose
pose = mp_pose.Pose()
cap = cv2.VideoCapture(0)

# Exercise variables
current_repetition = 0
current_sets = 0
is_holding = False
hold_start_time = 0
total_hold_frames = 0
correct_hold_frames = 0
stage = "down" # "down" or "up"

# AI variables
sequence = []
predictions = []
frame_count = 0

# Display variables
current_pred_text = "Detecting..."
feedback_msg = "Steady..."
feedback_color = (255, 255, 255)

# Joints indications
L_SHOULDER, L_ELBOW, L_WRIST = 11, 13, 15
L_HIP, L_KNEE, L_ANKLE = 23, 25, 27
R_SHOULDER, R_ELBOW, R_WRIST = 12, 14, 16
R_HIP, R_KNEE, R_ANKLE = 24, 26, 28
bone_pairs = [(0,1),(1,2),(2,3),(12,14),(14,16),(11,13),(13,15),(11,12),(11,23),(12,24),(24,26),(26,28),(23,25),(25,27)]

# Loop
print("\nStarting Camera... Press 'ESC' to finish session.")
while True:
    ret, frame = cap.read()
    if not ret: break
    
    frame = cv2.flip(frame, 1)
    h, w, _ = frame.shape
    frame_count += 1
    image = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
    results = pose.process(image)
    
    angles = {"L_Elbow": 0, "L_Knee": 0, "R_Elbow": 0, "R_Knee": 0, "R_Shoulder": 0, "L_Shoulder": 0, "R_Hip": 0}
    actual_angle = 0

    if results.pose_landmarks:
        lm = results.pose_landmarks.landmark
        
        # Angle calculation
        angles["L_Elbow"] = calculate_angle([lm[L_SHOULDER].x, lm[L_SHOULDER].y], [lm[L_ELBOW].x, lm[L_ELBOW].y], [lm[L_WRIST].x, lm[L_WRIST].y])
        angles["L_Knee"] = calculate_angle([lm[L_HIP].x, lm[L_HIP].y], [lm[L_KNEE].x, lm[L_KNEE].y], [lm[L_ANKLE].x, lm[L_ANKLE].y])
        angles["R_Elbow"] = calculate_angle([lm[R_SHOULDER].x, lm[R_SHOULDER].y], [lm[R_ELBOW].x, lm[R_ELBOW].y], [lm[R_WRIST].x, lm[R_WRIST].y])
        angles["R_Knee"] = calculate_angle([lm[R_HIP].x, lm[R_HIP].y], [lm[R_KNEE].x, lm[R_KNEE].y], [lm[R_ANKLE].x, lm[R_ANKLE].y])
        angles["R_Shoulder"] = calculate_angle([lm[R_HIP].x, lm[R_HIP].y], [lm[R_SHOULDER].x, lm[R_SHOULDER].y], [lm[R_ELBOW].x, lm[R_ELBOW].y])
        angles["L_Shoulder"] = calculate_angle([lm[L_HIP].x, lm[L_HIP].y], [lm[L_SHOULDER].x, lm[L_SHOULDER].y], [lm[L_ELBOW].x, lm[L_ELBOW].y])
        angles["R_Hip"] = calculate_angle([lm[R_SHOULDER].x, lm[R_SHOULDER].y], [lm[R_HIP].x, lm[R_HIP].y], [lm[R_KNEE].x, lm[R_KNEE].y])

        actual_angle = angles.get(selected_info["joint"], 0)

        # View the corner on the left 
        y_pos = 150
        for joint, val in angles.items():
            cv2.putText(frame, f"{joint}: {int(val)}", (20, y_pos), cv2.FONT_HERSHEY_SIMPLEX, 0.5, (0, 255, 255), 1)
            y_pos += 25

        keypoints_list = [[l.x, l.y] for l in lm]
        sequence.append(np.array(keypoints_list).T)
        if len(sequence) > 300: sequence.pop(0)
        
        mp.solutions.drawing_utils.draw_landmarks(frame, results.pose_landmarks, mp_pose.POSE_CONNECTIONS)

        # Counter Logic
        in_target_range = selected_info["min"] <= actual_angle <= selected_info["max"]
        
        if in_target_range:
            if not is_holding:
                is_holding, hold_start_time = True, time.time()
            
            elapsed = time.time() - hold_start_time
            total_hold_frames += 1
            correct_hold_frames += 1
            feedback_msg = f"HOLDING: {int(elapsed)}s"
            feedback_color = (0, 255, 0)
            
            if elapsed >= USER_HOLD:
                if stage == "down":
                    stage = "up"
        else:
            if is_holding:
                total_hold_frames += 1 
            
            if stage == "up" and actual_angle < (selected_info["min"] - 15):
                current_repetition += 1
                stage = "down"
                is_holding = False
                speak(f"Good rep {current_repetition}")
                
                if current_repetition >= USER_REPS:
                    current_sets += 1
                    current_repetition = 0
                    speak(f"Set {current_sets} complete")
                    if current_sets >= USER_SETS:
                        speak("Workout complete")
                        break
            
            feedback_msg = "ADJUST POSITION"
            feedback_color = (0, 0, 255)
            if frame_count % 100 == 0:
                speak("Error in the exercise")

   
    # UI
    cv2.rectangle(frame, (0, 0), (w, 80), (0, 0, 0), -1)
    cv2.putText(frame, f"EXERCISE: {selected_info['name']}", (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (0, 255, 255), 2)
    cv2.putText(frame, f"SET: {current_sets+1}/{USER_SETS}  REPS: {current_repetition}/{USER_REPS}", (10, 65), cv2.FONT_HERSHEY_SIMPLEX, 0.7, (255, 255, 255), 2)
    
    cv2.putText(frame, feedback_msg, (20, h-30), cv2.FONT_HERSHEY_SIMPLEX, 1, feedback_color, 2)
    cv2.putText(frame, f"ANGLE: {int(actual_angle)}", (w-180, h-30), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (255, 255, 255), 2)

    cv2.imshow("PT Session Coach", frame)
    if cv2.waitKey(1) == 27: break

cap.release()
cv2.destroyAllWindows()

# Final Report

# Performance score
perf_score = int((correct_hold_frames / total_hold_frames) * 100) if total_hold_frames > 0 else 0

# Completion rate
total_planned = USER_SETS * USER_REPS
total_done = (current_sets * USER_REPS) + current_repetition
completion_rate = int((total_done / total_planned) * 100) if total_planned > 0 else 0

# Improvement rate
improvement_rate = int((perf_score * 0.6) + (completion_rate * 0.4))

print("\n" + "="*40)
print("         PATIENT REPORT          ")
print("="*40)
print(f"Performance Score: {perf_score}%")
print(f"Improvement Rate:  {improvement_rate}%")
print(f"Completion Rate:   {completion_rate}%")
print("="*40)
print("Great job! Keep it up.")
speak("Workout complete. Check your report.")
