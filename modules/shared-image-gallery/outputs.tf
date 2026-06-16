output "gallery_id" {
  value       = azurerm_shared_image_gallery.this.id
  description = "Resource ID of the Shared Image Gallery"
}

output "gallery_name" {
  value = azurerm_shared_image_gallery.this.name
}

output "gallery_unique_name" {
  value = azurerm_shared_image_gallery.this.unique_name
}

output "image_ids" {
  value = {
    windows_server_2022      = azurerm_shared_image.windows_server_2022.id
    windows_server_2022_core = azurerm_shared_image.windows_server_2022_core.id
    ubuntu_2204              = azurerm_shared_image.ubuntu_2204.id
    rhel_9                   = azurerm_shared_image.rhel_9.id
  }
  description = "Map of image definition names to resource IDs — pass to landing zone modules to enforce approved images"
}

output "resource_group_name" {
  value = azurerm_resource_group.gallery.name
}
