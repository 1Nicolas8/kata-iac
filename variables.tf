variable "prefijo" {
  description = "Prefijo de los nombres. Permite un solo despliegue de Kata por cuenta."
  type        = string
  default     = "kata"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,20}$", var.prefijo))
    error_message = "El prefijo debe empezar con una letra minuscula y tener entre 2 y 21 caracteres."
  }
}

variable "cidr_vpc" {
  description = "Rango de la red privada de la plataforma."
  type        = string
  default     = "10.0.0.0/16"
}

variable "tipo_instancia" {
  description = "Tipo de las instancias EC2 de la API y de los workers. t3.micro cabe en la capa gratuita."
  type        = string
  default     = "t3.micro"
}

variable "clase_base" {
  description = "Clase de la instancia de RDS PostgreSQL."
  type        = string
  default     = "db.t4g.micro"
}

variable "workers_maximo" {
  description = "Cantidad maxima de workers. El grupo arranca en cero y suma uno cuando la cola de ejecucion tiene mensajes."
  type        = number
  default     = 2

  validation {
    condition     = var.workers_maximo >= 1 && var.workers_maximo <= 4
    error_message = "El maximo de workers debe estar entre 1 y 4."
  }
}

variable "etiqueta_imagen" {
  description = "Etiqueta de las imagenes en el registro. El backend las publica; este repo no las construye."
  type        = string
  default     = "latest"
}

variable "tiempo_visibilidad_ejecucion" {
  description = "Segundos que un mensaje de ejecucion permanece invisible mientras un worker lo procesa. Debe superar el tiempo maximo de una ejecucion."
  type        = number
  default     = 300
}

variable "intentos_antes_de_fallidos" {
  description = "Veces que un mensaje puede recibirse antes de pasar a la cola de mensajes fallidos."
  type        = number
  default     = 5
}

variable "limite_peticiones_por_ip" {
  description = "Peticiones maximas por IP en cinco minutos, en todas las rutas, incluidas ejecutar y enviar."
  type        = number
  default     = 2000

  validation {
    condition     = var.limite_peticiones_por_ip >= 100
    error_message = "AWS WAF exige un limite de al menos 100 peticiones por IP."
  }
}

variable "retencion_respaldos_dias" {
  description = "Dias de respaldos automaticos de RDS."
  type        = number
  default     = 1
}

variable "puerto_api" {
  description = "Puerto en el que la imagen de la API escucha dentro de la instancia."
  type        = number
  default     = 3000
}
