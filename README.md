# Maren (مرن)

**A smart system for remote physical therapy monitoring and rehabilitation, using a mobile app and artificial intelligence.**

Graduation project, Department of Computer Science, Taibah University, 2026.

## Overview

Many physical therapy patients do not complete their treatment because frequent clinic visits are difficult. Maren lets patients perform rehabilitation exercises remotely: it tracks body movement in real time, gives immediate feedback on form, and generates performance reports for specialists.

## Features

- Exercise demonstration videos before starting
- Real-time movement tracking and feedback on incorrect movements
- Session reports for specialists
- Communication between patients and specialists
- Appointment requests, including home specialist visits

## How It Works

1. **Video capture:** the camera records the exercise.
2. **Pose estimation:** MediaPipe extracts body landmarks.
3. **Feature extraction:** keypoints are converted into spatiotemporal data.
4. **Classification:** an ST-GCN model identifies the exercise and evaluates performance.
5. **Feedback:** the user receives results in real time.

## Tech Stack

| Area | Tools |
|---|---|
| Mobile app | Flutter |
| AI and computer vision | Python, MediaPipe, OpenCV, ST-GCN |
| API | FastAPI |
| Database and backend | Supabase |

## Results

| Metric | Value |
|---|---|
| Average accuracy | 96.88% |
| Average response time | 0.35 s |
| Exercise types recognized | 8 |
| Users tested | 25+ |

## My Role (Atheer Alharbi)

- Developed the app's user interfaces and connected them to the database
- Selected the model type (ST-GCN)
- Helped clean the dataset
- Coordinated task distribution and managed team meetings

## Team

- Reham Sulaiman Alfaqiri
- Fawz Muqbil Almutairi
- Atheer Ghazi Alharbi
- Shahd Adel Ateq
- Rehab Abdulrahman Aljuhani
- Nouf Mohammed Aljohani

**Supervisor:** Dr. Huda Abbas

## Future Work

- Support more languages
- Improve the accuracy of movement analysis
- Integrate the system with hospitals to support specialists

## Documentation

See [Maren_documentation.pdf](Maren_documentation.pdf) for full project details.
