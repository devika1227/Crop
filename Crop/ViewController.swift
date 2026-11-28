//
//  ViewController.swift
//  Crop
//
//  Created by Devika on 28/11/2026.
//

import UIKit

class ViewController: UIViewController {

    @IBOutlet weak var imageCropView: ImageCropView!
    @IBOutlet weak var constraintEqualHeight: NSLayoutConstraint!
    @IBOutlet weak var constraintEqualWidth: NSLayoutConstraint!
    
    @IBOutlet weak var maxButton: UIButton!
    @IBOutlet weak var rect11Button: UIButton!
    @IBOutlet weak var rect34Button: UIButton!
    @IBOutlet weak var rect43Button: UIButton!

    @IBOutlet weak var okButton: UIButton!
    
    private var capturedImage = UIImage(named: "CropImg")
    private var ratioType = ImageCropView.RatioType.max

    override func viewDidLoad() {
        super.viewDidLoad()
        okButton.layer.cornerRadius = okButton.frame.size.width / 2
        
        constraintEqualWidth.constant = imageCropView.padding * 2
        constraintEqualHeight.constant = imageCropView.padding * 2
        self.imageCropView.cropAlpha = 0.0
        self.imageCropView.updateImage(image: capturedImage)
        maxButton.isSelected = true
        self.imageCropView.ratioType = ratioType
    }
    
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        let newConstraintEqualWidth = self.constraintEqualWidth.constraintWithMultiplier(0.75)
        let newConstraintEqualHeight = self.constraintEqualHeight.constraintWithMultiplier(0.75)
        
        let workItem = DispatchWorkItem {
            self.constraintEqualWidth.isActive = false
            self.constraintEqualHeight.isActive = false
            self.constraintEqualWidth = newConstraintEqualWidth
            self.constraintEqualHeight = newConstraintEqualHeight
            UIView.animate(withDuration: 0.4) {
                self.constraintEqualWidth.isActive = true
                self.constraintEqualHeight.isActive = true
                self.view.layoutIfNeeded()
            } completion: { _ in
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                    self.initializeCropView()
                    UIView.animate(withDuration: 0.25, delay: 0.1) {
                        self.imageCropView.cropAlpha = 1.0
                        self.imageCropView.cropLineColor = .white
                    }
                }
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1, execute: workItem)
    }
    
    @IBAction func ratioButtonActions(_ sender: UIButton) {
        if let type = ImageCropView.RatioType.init(rawValue: sender.tag), self.ratioType != type {
            switch self.ratioType {
            case .max:
                self.maxButton.isSelected = false
            case .square:
                self.rect11Button.isSelected = false
            case .rect3x4:
                self.rect34Button.isSelected = false
            case .rect4x3:
                self.rect43Button.isSelected = false
            }
            sender.isSelected = true
            self.imageCropView.ratioType = type
            self.ratioType = type
        }
    }
    
    @IBAction func okButtonAction(_ sender: Any) {
        imageCropView?.crop { [weak self] error, croppedImage in
            guard let self = self, error == nil, let croppedImage = croppedImage else { return }
            imageCropView.updateImage(image: croppedImage)
            switch ratioType {
            case .max: break
            case .square:
                self.rect11Button.isSelected = false
            case .rect3x4:
                self.rect34Button.isSelected = false
            case .rect4x3:
                self.rect43Button.isSelected = false
            }
            ratioType = .max
            maxButton.isSelected = true
            imageCropView.ratioType = ratioType
        }
    }
    
    private func initializeCropView() {
        guard let image = self.capturedImage else { return }
        imageCropView?.image = image
    }
}

extension NSLayoutConstraint {
    func constraintWithMultiplier(_ multiplier: CGFloat) -> NSLayoutConstraint {
        return NSLayoutConstraint(item: self.firstItem!, attribute: self.firstAttribute, relatedBy: self.relation, toItem: self.secondItem, attribute: self.secondAttribute, multiplier: multiplier, constant: self.constant)
    }
}
