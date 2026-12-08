function PD=CSTransRobust(n,PD,WorldCTs,ImgCTs,rho)
	if WorldCTs~=0 | ImgCTs~=0
		CamParams=estimateCameraParameters(ImgCTs,WorldCTs,'ImageSize',PD(1).ImgSize); % Section 2.1.4
	else
		CamParams=cameraParameters('ImageSize',PD(1).ImgSize,'K',[1,0,1;0,1,1;0,0,1],'WorldPoints',PD(1).Xos','RotationVectors',[0,0,0],'TranslationVectors',[0,0,0]);
		WorldCTs=PD(1).Xos'; ImgCTs=PD(1).Xos';
	end
	Extr=estimateExtrinsics(undistortPoints(ImgCTs(:,:,end),CamParams),WorldCTs,CamParams.Intrinsics);
	Tspec=rigidtform3d(Extr.R,Extr.Translation-[0,0,rho]*Extr.R'); % Equation (6)
	for d=1:n
		Xds(1,:)=PD(d).Xos(1,:)+PD(d).P(1,:); % Equation (24)
		Xds(2,:)=PD(d).Xos(2,:)+PD(d).P(7,:); % Equation (24)
		indValid=find((isnan(Xds(1,:))+isnan(Xds(2,:)))==0); % determine indices of invalid subsets so that they are not analysed (which causes code to crash)
		PD(d).Xow(:,indValid)=img2world2d(undistortPoints(PD(d).Xos(:,indValid)',CamParams),Tspec,CamParams.Intrinsics)';
		Xdw(:,indValid)=img2world2d(undistortPoints(Xds(:,indValid)',CamParams),Tspec,CamParams.Intrinsics)';  
		PD(d).Uw=Xdw-PD(d).Xow; % Equation (26)
		PD(d).CamParams=CamParams;
	end