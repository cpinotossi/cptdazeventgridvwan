# vWAN Hub with Event Grid Monitoring

Terraform configuration that creates:
- Azure Virtual WAN with Hub (hub subscription)
- Spoke VNet connected to vWAN Hub (spoke subscription)
- Event Grid System Topics monitoring connection changes in both subscriptions

## Prerequisites

- **Service Principal** with Contributor role on both subscriptions
- **Terraform** v1.0+

## Deployment

```bash
# Configure terraform.tfvars with your SP credentials
terraform init
terraform apply
```

> **Note**: vWAN Hub provisioning takes 20-30 minutes.

## Testing

Use the [eventgrid-demo.ipynb](eventgrid-demo.ipynb) notebook to:
- Verify Event Grid configuration
- Monitor and retrieve events from Service Bus queues
- Test connection state changes

## Cleanup

```bash
terraform destroy
```

---

## Appendix: Running Jupyter Notebooks in VS Code

### Installation

1. **Install Python extension**
   - Open VS Code Extensions (`Ctrl+Shift+X`)
   - Search for "Python" and install the Microsoft Python extension

2. **Install Jupyter extension**
   - Search for "Jupyter" and install the Microsoft Jupyter extension

3. **Install Python packages**
   ```bash
   pip install jupyter ipykernel azure-identity azure-servicebus
   ```

### Running the Notebook

1. Open `eventgrid-demo.ipynb` in VS Code
2. Click "Select Kernel" in the top-right corner
3. Choose your Python environment
4. Run cells with `Shift+Enter` or click the play button
