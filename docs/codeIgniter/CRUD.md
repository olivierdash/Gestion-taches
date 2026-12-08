# Tuto complet

## MVC

### Model

```php
<?php

namespace App\Models;

use CodeIgniter\Model;

class UserModel extends Model
{
    protected $table      = 'users';
    protected $primaryKey = 'id';

    // Only columns listed here can be inserted or updated
    protected $allowedFields = ['name', 'email', 'status'];
}
```

### Controller REST Dans (app/Controllers/Api/Users.php)

```php
<?php

namespace App\Controllers\Api;

use CodeIgniter\RESTful\ResourceController;

class Users extends ResourceController
{
    protected $modelName = 'App\Models\UserModel';
    protected $format    = 'json';

    // GET /api/users
    public function index()
    {
        return $this->respond($this->model->findAll());
    }

    // GET /api/users/{id}
    public function show($id = null)
    {
        $user = $this->model->find($id);

        if (! $user) {
            return $this->failNotFound('User not found');
        }

        return $this->respond($user);
    }

    // POST /api/users
    public function create()
    {
        $data = $this->request->getJSON(true) ?? $this->request->getPost();

        if ($this->model->insert($data)) {
            $data['id'] = $this->model->getInsertID();

            return $this->respondCreated([
                'status'  => 201,
                'message' => 'User created successfully',
                'data'    => $data,
            ]);
        }

        return $this->failValidationErrors($this->model->errors());
    }

    // PUT or PATCH /api/users/{id}
    public function update($id = null)
    {
        // 1. Verify the record exists first
        if (! $this->model->find($id)) {
            return $this->failNotFound('User not found');
        }

        // 2. Read raw JSON or URL-encoded form data
        $data = $this->request->getJSON(true) ?? $this->request->getRawInput();

        // 3. Perform the update
        if ($this->model->update($id, $data)) {
            return $this->respond([
                'status'  => 200,
                'message' => 'User updated successfully',
                'data'    => $data,
            ]);
        }

        return $this->failValidationErrors($this->model->errors());
    }

    // DELETE /api/users/{id}
    public function delete($id = null)
    {
        // 1. Verify the record exists first
        if (! $this->model->find($id)) {
            return $this->failNotFound('User not found');
        }

        // 2. Delete the record
        if ($this->model->delete($id)) {
            return $this->respondDeleted([
                'status'  => 200,
                'message' => 'User deleted successfully',
            ]);
        }

        return $this->failServerError('Could not delete user');
    }
}
```

### Configurer routes (app/Config/Routes.php)

```php
// Maps /api/users to App\Controllers\Api\Users
$routes->resource('api/users', ['controller' => 'Api\Users']);
```

## Cors

### Configure Allowed Origins (app/Config/Cors.php)

```php
<?php

namespace Config;

use CodeIgniter\Config\BaseConfig;

class Cors extends BaseConfig
{
    public array $default = [
        // Add your Vue dev server URL (and production domain later)
        'allowedOrigins'         => ['http://localhost:5173'],
        'allowedOriginsPatterns' => [],
        'supportsCredentials'    => false,
        'allowedHeaders'         => ['Content-Type', 'Authorization', 'X-Requested-With'],
        'exposedHeaders'         => [],
        'allowedMethods'         => ['GET', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS'],
        'maxAge'                 => 7200,
    ];
}
```

### Apply the Filter to API Routes (app/Config/Filters.php)

```php
public array $filters = [
    'cors' => [
        'before' => ['api/*'],
        'after'  => ['api/*'],
    ],
];
```

## API

```bash
npm install axios
```

###  Create src/services/api.js

```js
import axios from 'axios';

// 1. Create a configured Axios instance
const apiClient = axios.create({
  // Uses Vite env variable if set, otherwise falls back to local CI4 server
  baseURL: import.meta.env.VITE_API_URL || 'http://localhost:8080/api',
  headers: {
    'Content-Type': 'application/json',
    'Accept': 'application/json',
  },
  timeout: 10000, // 10 seconds timeout
});

// 2. Request Interceptor (Automatically attaches Auth Token if present)
apiClient.interceptors.request.use(
  (config) => {
    const token = localStorage.getItem('token');
    if (token) {
      config.headers.Authorization = `Bearer ${token}`;
    }
    return config;
  },
  (error) => Promise.reject(error)
);

// 3. Response Interceptor (Centralized error handling)
apiClient.interceptors.response.use(
  (response) => response.data, // Unwraps Axios response so you get CI4's JSON directly
  (error) => {
    // Handle 401 Unauthorized globally (e.g., redirect to login)
    if (error.response && error.response.status === 401) {
      localStorage.removeItem('token');
      // window.location.href = '/login';
    }
    return Promise.reject(error);
  }
);

// 4. Resource-specific API methods matching CI4's ResourceController
export const userService = {
  getAll() {
    return apiClient.get('/users');
  },
  getById(id) {
    return apiClient.get(`/users/${id}`);
  },
  create(data) {
    return apiClient.post('/users', data);
  },
  update(id, data) {
    return apiClient.put(`/users/${id}`, data);
  },
  delete(id) {
    return apiClient.delete(`/users/${id}`);
  },
};

export default apiClient;
```

## Vue

```vue
<script setup>
import { ref, onMounted } from 'vue';
import { userService } from '@/services/api';

const users = ref([]);
const errors = ref({});
const form = ref({ name: '', email: '' });

// Fetch all users
const loadUsers = async () => {
  try {
    users.value = await userService.getAll();
  } catch (err) {
    console.error('Failed to load users:', err);
  }
};

// Create user and catch CI4 validation errors (HTTP 400)
const saveUser = async () => {
  errors.value = {};
  try {
    await userService.create(form.value);
    form.value = { name: '', email: '' };
    await loadUsers();
  } catch (err) {
    // CodeIgniter's failValidationErrors() sends errors inside err.response.data.messages
    if (err.response?.status === 400) {
      errors.value = err.response.data.messages || {};
    }
  }
};

// Delete user
const removeUser = async (id) => {
  try {
    await userService.delete(id);
    await loadUsers();
  } catch (err) {
    console.error('Failed to delete user:', err);
  }
};

onMounted(loadUsers);
</script>
```
