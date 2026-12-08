function PD=CSTransRobust(n,PD,WorldCTs,ImgCTs,rho)
	% Requires MATLAB R2022b or later (premultiply convention: K, rigidtform3d, estimateExtrinsics, img2world2d)
	% WorldCTs may alternatively be a cameraParameters object (e.g. exported from the Camera Calibrator app), in which case ImgCTs is ignored
	if isa(WorldCTs,'cameraParameters')
		CamParams=WorldCTs; % calibration performed beforehand
		Extr=CamParams.PatternExtrinsics(end); % world-to-camera transformation of the last calibration image
	elseif any(WorldCTs(:)~=0) || any(ImgCTs(:)~=0)
		CamParams=estimateCameraParameters(ImgCTs,WorldCTs,'ImageSize',PD(1).ImgSize); % Section 2.1.4
		Extr=estimateExtrinsics(undistortPoints(ImgCTs(:,:,end),CamParams),WorldCTs,CamParams.Intrinsics); % rigidtform3d, Xc=R*Xw+t (premultiply convention); estimateExtrinsics ignores lens distortion, hence the points are undistorted first
	else
		CamParams=[]; % no calibration: world CS coincides with the distorted sensor CS (units of pixels)
	end
	if ~isempty(CamParams)
		Tspec=rigidtform3d(Extr.R,Extr.Translation-(Extr.R*[0;0;rho])'); % Equation (6), premultiply form of T-[0,0,rho]*R
	end
	for d=1:n
		Xds(1,:)=PD(d).Xos(1,:)+PD(d).P(1,:); % Equation (24)
		Xds(2,:)=PD(d).Xos(2,:)+PD(d).P(7,:); % Equation (24)
		indValid=find((isnan(Xds(1,:))+isnan(Xds(2,:)))==0); % determine indices of invalid subsets so that they are not analysed (which causes code to crash)
		PD(d).Xow=NaN(2,size(Xds,2)); Xdw=NaN(2,size(Xds,2));
		if isempty(CamParams)
			PD(d).Xow(:,indValid)=PD(d).Xos(:,indValid); Xdw(:,indValid)=Xds(:,indValid);
		else
			PD(d).Xow(:,indValid)=img2world2d(undistortPoints(PD(d).Xos(:,indValid)',CamParams),Tspec,CamParams.Intrinsics)';
			Xdw(:,indValid)=img2world2d(undistortPoints(Xds(:,indValid)',CamParams),Tspec,CamParams.Intrinsics)';
		end
		PD(d).Uw=Xdw-PD(d).Xow; % Equation (26)
		PD(d).CamParams=CamParams;
	end
