import numpy as np
import os

# Reading keypoints from file
def read_keypoints(file_path):
    data = []
    if not os.path.exists(file_path): return None
    with open(file_path, 'r') as f:
        for line in f:
            values = list(map(float, line.strip().split()))
            frame = np.array(values).reshape(-1, 2)
            data.append(frame)
    return np.array(data)

# Calculating the angle between three points
def calculate_angle(a, b, c):
    a, b, c = np.array(a), np.array(b), np.array(c)
    ba, bc = a - b, c - b
    norm_ba, norm_bc = np.linalg.norm(ba), np.linalg.norm(bc)
    if norm_ba == 0 or norm_bc == 0: return 0
    cosine = np.clip(np.dot(ba, bc) / (norm_ba * norm_bc), -1.0, 1.0)
    return np.degrees(np.arccos(cosine))

# paths
file_path = "datav3_final/train/7/12_0_12_cam0_p2d.txt"
output_file = "angle/0/angles_08_1_08_cam0.txt"

# Joints indications
L_SHOULDER, L_ELBOW, L_WRIST = 11, 13, 15
L_HIP, L_KNEE, L_ANKLE = 23, 25, 27
R_SHOULDER, R_ELBOW, R_WRIST = 12, 14, 16
R_HIP, R_KNEE, R_ANKLE = 24, 26, 28

if os.path.exists(file_path):
    keypoints = read_keypoints(file_path)
    print(f"Total frames: {len(keypoints)}")

    os.makedirs(os.path.dirname(output_file), exist_ok=True)
    
    # Lists for storing angles
    stats = {
        "L_Elbow": [], "L_Knee": [],
        "R_Elbow": [], "R_Knee": []
    }

    with open(output_file, 'w') as f:
        f.write("L_Elbow L_Knee R_Elbow R_Knee\n")
        
        for frame in range(len(keypoints)):
            l_e = calculate_angle(keypoints[frame][L_SHOULDER], keypoints[frame][L_ELBOW], keypoints[frame][L_WRIST])
            l_k = calculate_angle(keypoints[frame][L_HIP], keypoints[frame][L_KNEE], keypoints[frame][L_ANKLE])
            r_e = calculate_angle(keypoints[frame][R_SHOULDER], keypoints[frame][R_ELBOW], keypoints[frame][R_WRIST])
            r_k = calculate_angle(keypoints[frame][R_HIP], keypoints[frame][R_KNEE], keypoints[frame][R_ANKLE])

            stats["L_Elbow"].append(l_e)
            stats["L_Knee"].append(l_k)
            stats["R_Elbow"].append(r_e)
            stats["R_Knee"].append(r_k)

            f.write(f"{l_e:.6f} {l_k:.6f} {r_e:.6f} {r_k:.6f}\n")

        # Calculating statistics (average, minimum, maximum) for each joint
        f.write("\n" + "="*30 + "\n")
        f.write("FINAL STATISTICS (Min, Max, Mean)\n")
        f.write("="*30 + "\n")

        print("\nResults Summary:")
        for joint, values in stats.items():
            min_val = np.min(values)
            max_val = np.max(values)
            mean_val = np.mean(values)
            
            result_line = f"{joint} -> Min: {min_val:.2f}, Max: {max_val:.2f}, Mean: {mean_val:.2f}"
            f.write(result_line + "\n")
            print(result_line)

    print(f"\nAll stats saved to: {output_file}")
else:
    print("File not found:", file_path)
