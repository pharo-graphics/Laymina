"
I test `LmAngledLineLayout`: nodes follow the angle, in order, and consecutive nodes keep the gap whatever their sizes.
"
Class {
	#name : 'LmAngledLineLayoutTest',
	#superclass : 'TestCase',
	#category : 'Laymina-Tests',
	#package : 'Laymina-Tests'
}

{ #category : 'tests' }
LmAngledLineLayoutTest >> resultOf: anArrayOfExtents layout: aLayout [

	| graph |
	graph := LmGraph new.
	graph layout: aLayout.
	anArrayOfExtents doWithIndex: [ :each :index | graph addNode: index extent: each ].
	^ graph computeLayout
]

{ #category : 'tests' }
LmAngledLineLayoutTest >> testAngleNinetyGoesDown [

	| result |
	result := self
		          resultOf: {
			          (10 @ 10).
			          (10 @ 20) }
		          layout: (LmAngledLineLayout new
			           angle: 90;
			           gap: 5;
			           yourself).
	self assert: ((result boundsOfModel: 2) origin - (result boundsOfModel: 1) origin) rounded equals: 0 @ 15
]

{ #category : 'tests' }
LmAngledLineLayoutTest >> testAngleZeroIsAHorizontalLine [

	| result |
	result := self
		          resultOf: {
			          (10 @ 10).
			          (10 @ 10).
			          (10 @ 10) }
		          layout: (LmAngledLineLayout new
			           angle: 0;
			           gap: 5;
			           yourself).
	self assert: ((1 to: 3) collect: [ :each | (result boundsOfModel: each) origin ]) equals: {
		(0 @ 0).
		(15 @ 0).
		(30 @ 0) }
]

{ #category : 'tests' }
LmAngledLineLayoutTest >> testNodesFollowTheAngle [

	| result first second |
	result := self
		          resultOf: {
			          (10 @ 10).
			          (10 @ 10) }
		          layout: (LmAngledLineLayout new
			           angle: 45;
			           yourself).
	first := (result boundsOfModel: 1) floatCenter.
	second := (result boundsOfModel: 2) floatCenter.
	self assert: second x > first x.
	self assert: (second x - first x - (second y - first y)) abs < 0.001
]

{ #category : 'tests' }
LmAngledLineLayoutTest >> testNodesOfAnySizeDoNotOverlap [

	| result |
	result := self
		          resultOf: {
			          (40 @ 10).
			          (10 @ 40).
			          (20 @ 20).
			          (60 @ 5) }
		          layout: (LmAngledLineLayout new
			           angle: 30;
			           gap: 1;
			           yourself).
	1 to: 3 do: [ :each | self deny: ((result boundsOfModel: each) intersects: (result boundsOfModel: each + 1)) ]
]
