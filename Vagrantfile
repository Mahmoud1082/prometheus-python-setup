# -*- mode: ruby -*-
# vi: set ft=ruby :

Vagrant.configure("2") do |config|
  config.vm.box = "cloud-image/ubuntu-24.04"

  # Host Manager Plugin
  config.hostmanager.enabled = true
  config.hostmanager.manage_guest = true
  config.hostmanager.manage_host = true

  python_app_ip = "192.168.56.21"
  node2_ip      = "192.168.56.22"
  monitoring_ip = "192.168.56.24"

  config.vm.define "python-app" do |app|
    app.vm.hostname = "python-app"
    app.vm.network "private_network", ip: python_app_ip
    app.vm.provider "virtualbox" do |vb|
      vb.memory = 1024
    end
  end

  config.vm.define "node2" do |node2|
    node2.vm.hostname = "node2"
    node2.vm.network "private_network", ip: node2_ip
    node2.vm.provider "virtualbox" do |vb|
      vb.memory = 1024
    end
  end

  config.vm.define "monitoring" do |monitoring|
    monitoring.vm.hostname = "monitoring"
    monitoring.vm.network "private_network", ip: monitoring_ip
    monitoring.vm.provider "virtualbox" do |vb|
      vb.memory = 1024
    end
  end
end
