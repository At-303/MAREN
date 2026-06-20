import os
import cv2
import mediapipe as mp

# activate mediapipe
mp_pose = mp.solutions.pose

# Data path
input_dir = "datav3_fixed"  

# point extraction function 
def process_video(video_path, output_path):
    # open video
    cap = cv2.VideoCapture(video_path)
    # start mediapipe 
    with mp_pose.Pose(
        static_image_mode=False,
        model_complexity=1,
        min_detection_confidence=0.5,
        min_tracking_confidence=0.5
    ) as pose:
        # open the save file
        with open(output_path, "w") as f:
            # read video frame by frame
            while cap.isOpened():
                ret, frame = cap.read()
                if not ret:
                    break
                # Converting from GBR to RGB
                frame_rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)

                # point extraction
                results = pose.process(frame_rgb)

                # check if the person is visible of not 
                if results.pose_landmarks:
                    keypoints = []

                    #  going through the extracted points
                    for lm in results.pose_landmarks.landmark:
                        # x,y 
                        keypoints.append(lm.x)
                        keypoints.append(lm.y)
                     
                    # save the points 
                    f.write(" ".join(map(str, keypoints)) + "\n")
                else:  
                    f.write(" ".join(["0"] * 66) + "\n")
    cap.release()


# Data browsing
for split in ["train", "val", "test"]:

    split_path = os.path.join(input_dir, split)
    # make sure the folder exists
    if not os.path.exists(split_path):
        print(f" folder not found: {split_path}")
        continue

    print(f"\n Processing {split}")

    # access all exercises
    for action in os.listdir(split_path):
        action_path = os.path.join(split_path, action)
        
        
        if not os.path.isdir(action_path):
            continue
        
        # reading videos
        for file in os.listdir(action_path):

            if not file.endswith(".mp4"):
                continue
            
            video_path = os.path.join(action_path, file)

            # create a points save file
            txt_name = file.replace(".mp4", "_p2d.txt")
            output_path = os.path.join(action_path, txt_name)

            print(f"Processing: {video_path}")
            
            # point extraction 
            process_video(video_path, output_path)

print("\nthe points were successfuly extracted")