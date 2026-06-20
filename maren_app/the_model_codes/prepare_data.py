import os
import numpy as np
import pickle
from tqdm import tqdm

# data path
DATA_PATH = r"C:\Users\TechTroniX\Downloads\st-gcn-master (4)\st-gcn-master\keypoints_RL"

# constants
MAX_FRAME = 300
NUM_JOINT = 33

#  bone pairs
bone_pairs = [
    (0,1),(1,2),(2,3),
    (12,14),(14,16),
    (11,13),(13,15),
    (11,12),(11,23),(12,24),
    (24,26),(26,28),
    (23,25),(25,27),
]

# load sample txt or npy
def load_sample(path):

    try:
        if path.endswith(".npy"):
            data = np.load(path)

        elif path.endswith(".txt"):
            data = np.loadtxt(path)

            # check the data format
            if data.ndim != 2 or data.shape[1] != NUM_JOINT * 2:
                return None
            # reshape form (T,33) to (T,V,C)
            data = data.reshape(-1, NUM_JOINT, 2)

        else:
            return None

        if data is None or len(data) == 0:
            return None

        return data

    except:
        return None

#  augmentation data for train 
def augment(data):

    # flip 
    flipped = data.copy()
    flipped[:, :, 0] = 1 - flipped[:, :, 0]

    # noise
    noise = np.random.normal(0, 0.01, data.shape)
    data_aug = data + noise

    return data_aug, flipped

#  Data preparation
def process_data(data):

    # (T, V, C) to (C, T, V, M)
    data = np.transpose(data, (2, 0, 1))
    data = np.expand_dims(data, axis=-1)

    # centering 
    data = data - data[:, :, 11:12, :]

    C, T, V, M = data.shape

    # padding
    if T < MAX_FRAME:
        pad = np.zeros((C, MAX_FRAME - T, V, M))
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

    return data


# dataset generation
def generate_dataset(split="train"):

    data_list = []
    label_list = []
     
    # Data path
    split_path = os.path.join(DATA_PATH, split)

    print(f"\n Reading: {split_path}")

    if not os.path.exists(split_path):
        print(" ERROR: Path not found")
        return
    
    # reading exercises
    class_folders = sorted(os.listdir(split_path))
    
    # going through each exercise
    for label, folder in enumerate(class_folders):
        
        # accessing the folder
        folder_path = os.path.join(split_path, folder)

        if not os.path.isdir(folder_path):
            continue
        
        # reading files
        files = sorted(os.listdir(folder_path))

        print(f"Class {label} → {len(files)} files")

        for file in tqdm(files, desc=f"{split} - class {label}"):

            if not (file.endswith(".npy") or file.endswith(".txt")):
                continue

            file_path = os.path.join(folder_path, file)
            
            # load data
            raw = load_sample(file_path)

            if raw is None:
                continue

            try:
                data_list.append(process_data(raw))
                label_list.append(label)

                # augmentation data for train 
                if split == "train":
                    data_aug, data_flip = augment(raw)

                    data_list.append(process_data(data_aug))
                    label_list.append(label)

                    data_list.append(process_data(data_flip))
                    label_list.append(label)

            except:
                continue
    print("Collected samples:", len(data_list))

    if len(data_list) == 0:
        print(" ERROR: No data found")
        return

    data_array = np.stack(data_list)

    #  save npy and pkl
    np.save(f"{split}_data.npy", data_array)

    with open(f"{split}_label.pkl", "wb") as f:
        pickle.dump((list(range(len(label_list))), label_list), f)
print(f" {split} done:", data_array.shape)

# start
if name == "main":

    generate_dataset("train")
    generate_dataset("val")
    generate_dataset("test")