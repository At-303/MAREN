import numpy as np

class Graph:
    def __init__(self, strategy='spatial'):
        self.num_node = 33
        self.center = 11  # منتصف الجسم

        self_link = [(i, i) for i in range(self.num_node)]

        neighbor_link = [
            (0,1),(1,2),(2,3),(3,7),
            (0,4),(4,5),(5,6),(6,8),
            (9,10),
            (11,12),
            (11,13),(13,15),(15,17),(15,19),(15,21),
            (12,14),(14,16),(16,18),(16,20),(16,22),
            (11,23),(12,24),
            (23,24),
            (23,25),(25,27),(27,29),(29,31),
            (24,26),(26,28),(28,30),(30,32)
        ]

        self.edge = self_link + neighbor_link

        self.hop_dis = self.get_hop_distance()

        self.A = self.get_adjacency(strategy)

    def get_hop_distance(self):
        A = np.zeros((self.num_node, self.num_node))

        for i, j in self.edge:
            A[i, j] = 1
            A[j, i] = 1

        hop_dis = np.zeros((self.num_node, self.num_node)) + np.inf
        transfer_mat = [np.linalg.matrix_power(A, d) for d in range(2)]
        arrive_mat = (np.stack(transfer_mat) > 0)

        for d in range(1, -1, -1):
            hop_dis[arrive_mat[d]] = d

        return hop_dis

    def normalize(self, A):
        Dl = np.sum(A, 0)
        Dn = np.zeros((self.num_node, self.num_node))

        for i in range(self.num_node):
            if Dl[i] > 0:
                Dn[i, i] = Dl[i] ** (-1)

        return np.dot(A, Dn)

    def get_adjacency(self, strategy):

        adjacency = np.zeros((self.num_node, self.num_node))

        for i, j in self.edge:
            adjacency[i, j] = 1
            adjacency[j, i] = 1

        adjacency = self.normalize(adjacency)

        if strategy == 'uniform':
            A = np.expand_dims(adjacency, axis=0)

        elif strategy == 'spatial':
            A_root = np.zeros_like(adjacency)
            A_close = np.zeros_like(adjacency)
            A_far = np.zeros_like(adjacency)

            for i in range(self.num_node):
                for j in range(self.num_node):

                    if adjacency[j, i] != 0:

                        if self.hop_dis[j, self.center] == self.hop_dis[i, self.center]:
                            A_root[j, i] = adjacency[j, i]

                        elif self.hop_dis[j, self.center] < self.hop_dis[i, self.center]:
                            A_close[j, i] = adjacency[j, i]

                        else:
                            A_far[j, i] = adjacency[j, i]

            A = np.stack((A_root, A_close, A_far))

        return A